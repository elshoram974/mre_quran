"""Rewrites an MPEG-1 Layer III file at one bit rate without touching the sound.

A player finds a time in a file of one bit rate by arithmetic; in a file of a
changing one it guesses from a coarse table, off by seconds. This copies every
frame's side information and Huffman data bit for bit and changes only the
headers' bit rate and padding, the back pointer into the bit reservoir and the
filler between, so a decoder gives the same samples (D-188). The rate is the
smallest that holds the densest frames.

Used for the recording of surah 39 by read 270 of mp3quran.net:

  python3 tool/audio/repack_mp3_cbr.py 039.mp3 \\
      ../mre_quran_global/recitations/mahmoud-husary/r5/039.mp3

Check that the sound is unchanged: both of these print the same SHA-256.

  ffmpeg -v error -i <file> -f s16le - | shasum -a 256
"""
import sys

RATES = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]
SAMPLE_RATES = [44100, 48000, 32000]


class Bits:
    def __init__(self, data):
        self.value = int.from_bytes(data, 'big')
        self.size = len(data) * 8
        self.at = 0

    def take(self, n):
        self.at += n
        return (self.value >> (self.size - self.at)) & ((1 << n) - 1)


def parse(data):
    """The frames of [data], after its ID3v2 tag."""
    at = 0
    tag = b''
    if data[:3] == b'ID3':
        size = 10 + ((data[6] << 21) | (data[7] << 14) | (data[8] << 7) | data[9])
        tag, at = data[:size], size
    frames = []
    skipped = 0
    while at + 4 <= len(data):
        h = data[at:at + 4]
        if not (h[0] == 0xFF and (h[1] & 0xFE) in (0xFA,) and 0 < h[2] >> 4 < 15 and (h[2] >> 2) & 3 != 3):
            if data[at:at + 3] == b'TAG' and len(data) - at == 128:
                break
            at += 1
            skipped += 1
            continue
        rate = RATES[h[2] >> 4]
        sample_rate = SAMPLE_RATES[(h[2] >> 2) & 3]
        padding = (h[2] >> 1) & 1
        size = 144 * rate * 1000 // sample_rate + padding
        if at + size > len(data):
            break
        frames.append((h, data[at:at + size], rate, sample_rate))
        at += size
    return tag, frames, skipped


def split(frames):
    """(header, side info, main data) of each frame, the reservoir resolved."""
    stream = bytearray()
    out = []
    for h, frame, _, _ in frames:
        assert h[1] & 1, 'CRC-protected frames are not handled'
        mono = h[3] >> 6 == 3
        side_size = 17 if mono else 32
        side = frame[4:4 + side_size]
        bits = Bits(side)
        back = bits.take(9)
        bits.take(5 if mono else 3)
        channels = 1 if mono else 2
        bits.take(4 * channels)
        used = 0
        for _granule in range(2):
            for _channel in range(channels):
                used += bits.take(12)
                bits.take(59 - 12)
        start = len(stream) - back
        stream += frame[4 + side_size:]
        length = (used + 7) // 8
        assert start >= 0 or length == 0, 'a frame points before the file'
        assert start + length <= len(stream), 'a frame runs past its own end'
        out.append((h, side, bytes(stream[start:start + length]) if length else b''))
    return out


def header(h, rate, padding):
    return bytes([h[0], h[1], (RATES.index(rate) << 4) | (h[2] & 0x0C) | (padding << 1) | (h[2] & 1), h[3]])


def sizes(count, rate, sample_rate):
    """Frame sizes and padding bits of [count] frames at one [rate]."""
    exact = 144 * rate * 1000
    rest = 0
    for _ in range(count):
        rest += exact % sample_rate
        padding = 0
        if rest >= sample_rate:
            rest -= sample_rate
            padding = 1
        yield exact // sample_rate + padding, padding


def lay_out(parts, rate, sample_rate):
    """The main data stream at [rate], or None when a frame does not fit."""
    capacity_end = 0
    written_end = 0
    plan = []
    for (h, side, main), (size, padding) in zip(parts, sizes(len(parts), rate, sample_rate)):
        capacity = size - 4 - len(side)
        start = max(written_end, capacity_end - 511)
        if start > capacity_end or start + len(main) > capacity_end + capacity:
            return None
        plan.append((h, side, main, capacity_end - start, start, capacity, padding))
        written_end = start + len(main)
        capacity_end += capacity
    return plan


def with_back_pointer(side, back):
    value = int.from_bytes(side, 'big')
    shift = len(side) * 8 - 9
    value = (value & ((1 << shift) - 1)) | (back << shift)
    return value.to_bytes(len(side), 'big')


def info_frame(first, rate, sample_rate, count, total):
    """The file's Xing frame made the "Info" frame of a constant bit rate."""
    h, frame = first[0], first[1]
    size = 144 * rate * 1000 // sample_rate
    side_size = 17 if h[3] >> 6 == 3 else 32
    at = 4 + side_size
    assert frame[at:at + 4] == b'Xing'
    flags = int.from_bytes(frame[at + 4:at + 8], 'big')
    field = at + 8
    # No table of 100 points: it is coarse (1/256 of the file, seconds here),
    # and without it a player computes the place from the one bit rate.
    body = bytearray(b'Info') + (flags & ~4).to_bytes(4, 'big')
    if flags & 1:
        body += count.to_bytes(4, 'big')
        field += 4
    if flags & 2:
        body += total.to_bytes(4, 'big')
        field += 4
    if flags & 4:
        field += 100
    body += frame[field:]
    out = bytearray(header(h, rate, 0)) + bytes(side_size) + body
    out += bytes(max(0, size - len(out)))
    # What lies past the frame's new length is filler of the old, larger one.
    assert not any(out[size:]), 'the header frame does not fit the new rate'
    return bytes(out[:size])


def main(source, target):
    """Writes [source] at one bit rate to [target] and reads it back."""
    data = open(source, 'rb').read()
    tag, frames, skipped = parse(data)
    sample_rate = frames[0][3]
    side_size = 17 if frames[0][0][3] >> 6 == 3 else 32
    xing = frames[0][1][4 + side_size:8 + side_size]
    histogram = {}
    for _, _, rate, _ in frames:
        histogram[rate] = histogram.get(rate, 0) + 1
    print('frames', len(frames), 'skipped bytes', skipped, 'id3', len(tag), 'first', xing, 'rates', sorted(histogram.items()))
    assert xing == b'Xing'
    audio = frames[1:]
    assert all(f[3] == sample_rate for f in audio)
    parts = split(audio)
    for rate in RATES[1:]:
        plan = lay_out(parts, rate, sample_rate)
        if plan:
            break
    print('smallest constant rate that holds every frame:', rate, 'kbps')
    end = plan[-1][4] + len(plan[-1][2])
    stream = bytearray(sum(p[5] for p in plan))
    assert end <= len(stream)
    for _, _, main_data, _, start, _, _ in plan:
        stream[start:start + len(main_data)] = main_data
    body = bytearray()
    at = 0
    for h, side, _, back, _, capacity, padding in plan:
        body += header(h, rate, padding) + with_back_pointer(side, back) + stream[at:at + capacity]
        at += capacity
    first_size = 144 * rate * 1000 // sample_rate
    total = first_size + len(body)
    out = tag + info_frame(frames[0], rate, sample_rate, len(plan), total) + bytes(body)
    open(target, 'wb').write(out)
    # Read back: every frame's sound data is what it was.
    _, again, lost = parse(out)
    assert lost == 0 and len(again) == len(frames)
    assert {f[2] for f in again} == {rate}
    for (_, side_a, main_a), (_, side_b, main_b) in zip(parts, split(again[1:])):
        assert main_a == main_b
        assert with_back_pointer(side_a, 0) == with_back_pointer(side_b, 0)
    print('wrote', len(out), 'bytes; every frame carries the same sound data')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
