"""Store target sizes and where each goes: the ones a store asks for, no others
(README.md)."""
from dataclasses import dataclass


@dataclass(frozen=True)
class Shots:
    size: tuple
    raw: str            # folder under app_assets/store/raw
    frame: str          # a key of page.FRAMES
    count: tuple        # (min, max) per language
    max_bytes: int
    folder: str         # under the store's folder for a language
    mockup: str         # folder under app_assets/screens_mockup
    prefix: str = ""    # of the file name, where devices share a folder
    store: str = "apple"  # apple, play or huawei


@dataclass(frozen=True)
class Art:
    size: tuple
    safe: tuple         # x, y, w, h
    frame: str
    raw: str
    mockup: str         # folder under app_assets/screens_mockup
    name: str           # the file's name there
    store: str = "apple"


MB = 1024 * 1024


def apple(size, raw, frame, device):
    return Shots(size, raw, frame, (1, 10), 10 * MB, "", f"ios/{device}", f"{device}_")


def play(size, raw, frame, folder, least, device):
    return Shots(size, raw, frame, (least, 8), 8 * MB, folder, f"android/{device}", store="play")


SHOTS = {
    "ios_iphone": apple((1206, 2622), "iphone", "iphone", "iphone"),
    "ios_duo_inner": apple((2853, 2007), "duo_inner", "duo", "duo_inner"),
    "ios_duo_outer": apple((1398, 2034), "duo_outer", "duo", "duo_outer"),
    "ios_ipad13": apple((2064, 2752), "ipad13", "ipad", "ipad"),
    "play_phone": play((1080, 1920), "android_phone", "android", "phoneScreenshots", 2, "phone"),
    "play_tablet7": play((1215, 2160), "android_tablet7", "android_tablet",
                         "sevenInchScreenshots", 4, "tablet7"),
    "play_tablet10": play((1620, 2880), "android_tablet10", "android_tablet",
                          "tenInchScreenshots", 4, "tablet10"),
    "huawei_phone": Shots((720, 1280), "android_phone", "android", (3, 5), 2 * MB,
                          "screenshots", "huawei/phone", store="huawei"),
}

ART = {
    "apple_header": Art((3840, 1646), (1097, 493, 1646, 661), "iphone", "iphone",
                        "ios/header", "apple_header"),
    "apple_search": Art((3840, 2560), (836, 765, 2168, 1030), "iphone", "iphone",
                        "ios/search", "apple_search"),
    "play_feature": Art((1024, 500), (64, 40, 896, 420), "android", "android_phone",
                        "android/feature", "feature_graphic", "play"),
}
