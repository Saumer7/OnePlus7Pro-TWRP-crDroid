// Debug helper: dump the Keymaster 4.0 authorizations of a key blob file.
// Used to find out why the QTI TA rejects vold's GCM begin parameters for the
// existing /metadata metadata-encryption key blob.
//
// Usage: kmchars <blob-file>
#include <android/hardware/keymaster/4.0/IKeymasterDevice.h>
#include <ctype.h>
#include <inttypes.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>

#include <fstream>
#include <iterator>
#include <vector>

using android::hardware::keymaster::V4_0::ErrorCode;
using android::hardware::keymaster::V4_0::IKeymasterDevice;
using android::hardware::keymaster::V4_0::KeyCharacteristics;
using android::hardware::keymaster::V4_0::KeyParameter;

static const char* tag_name(uint32_t tag) {
    switch (tag) {
        case 0x20000001: return "PURPOSE";
        case 0x10000002: return "ALGORITHM";
        case 0x30000003: return "KEY_SIZE";
        case 0x20000004: return "BLOCK_MODE";
        case 0x20000005: return "DIGEST";
        case 0x20000006: return "PADDING";
        case 0xb0000007: return "CALLER_NONCE";
        case 0x30000008: return "MIN_MAC_LENGTH";
        case 0x3000016b: return "MAC_LENGTH";
        case 0x900000d9: return "APPLICATION_ID";
        case 0x70000112: return "STORAGE_KEY";
        case 0x30000101: return "OS_VERSION";
        case 0x30000102: return "OS_PATCHLEVEL";
        case 0x3000010e: return "VENDOR_PATCHLEVEL";
        case 0x3000010f: return "BOOT_PATCHLEVEL";
        case 0x70000005: return "ROLLBACK_RESISTANCE";
        case 0x60000108: return "CREATION_DATETIME";
        case 0x1000011e: return "ORIGIN";
        case 0x70000007: return "NO_AUTH_REQUIRED";
        default: return "?";
    }
}

static void dump(const char* which,
                 const android::hardware::hidl_vec<KeyParameter>& params) {
    printf("%s (%zu):\n", which, (size_t)params.size());
    for (const auto& p : params) {
        uint32_t v = 0;
        memcpy(&v, &p.f, sizeof(v));
        printf("  tag=0x%08" PRIx32 " (%-20s) int=%" PRIu32 " (0x%" PRIx32 ")",
               (uint32_t)p.tag, tag_name((uint32_t)p.tag), v, v);
        if (p.blob.size() > 0) {
            printf(" blob(%zu)=", (size_t)p.blob.size());
            for (size_t i = 0; i < p.blob.size() && i < 8; i++) printf("%02x", p.blob[i]);
        }
        printf("\n");
    }
}

int main(int argc, char** argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s <blob-file>\n", argv[0]);
        return 2;
    }
    std::ifstream f(argv[1], std::ios::binary);
    std::vector<uint8_t> blob((std::istreambuf_iterator<char>(f)),
                              std::istreambuf_iterator<char>());
    if (blob.empty()) {
        fprintf(stderr, "cannot read %s\n", argv[1]);
        return 2;
    }
    printf("file %s size %zu head:", argv[1], blob.size());
    for (size_t i = 0; i < 24 && i < blob.size(); i++) printf(" %02x", blob[i]);
    printf("\n");
    // keystore2's km_compat wraps HIDL Keymaster blobs with "pKMblob\0".
    bool nowrap = (argc > 2 && strcmp(argv[2], "nowrap") == 0);
    if (!nowrap && blob.size() > 8 && memcmp(blob.data(), "pKMblob\0", 8) == 0) {
        printf("stripping pKMblob(0) wrapper\n");
        blob.erase(blob.begin(), blob.begin() + 8);
    }

    std::vector<uint8_t> clientId;
    for (int a = 2; a < argc; a++) {
        std::string arg = argv[a];
        if (arg == "nowrap") continue;
        if (arg.size() % 2 == 0) {
            bool hex = true;
            for (char c : arg) {
                if (!isxdigit((unsigned char)c)) { hex = false; break; }
            }
            if (hex) {
                for (size_t i = 0; i < arg.size(); i += 2) {
                    clientId.push_back((uint8_t)strtoul(arg.substr(i, 2).c_str(), nullptr, 16));
                }
                printf("clientId/appId %zu bytes\n", clientId.size());
            }
        }
    }

    auto dev = IKeymasterDevice::getService();
    if (dev == nullptr) {
        fprintf(stderr, "no android.hardware.keymaster@4.0 service\n");
        return 3;
    }

    bool done = false;
    ErrorCode err = ErrorCode::UNKNOWN_ERROR;
    KeyCharacteristics chars;
    auto rc = dev->getKeyCharacteristics(blob, clientId, {},
                                         [&](ErrorCode e, const KeyCharacteristics& c) {
                                             err = e;
                                             chars = c;
                                             done = true;
                                         });
    if (!rc.isOk()) {
        fprintf(stderr, "hidl call failed: %s\n", rc.description().c_str());
        return 4;
    }
    if (!done) {
        fprintf(stderr, "no callback\n");
        return 4;
    }
    printf("error=%d\n", (int)err);
    if (err != ErrorCode::OK) return 5;
    dump("hardwareEnforced", chars.hardwareEnforced);
    dump("softwareEnforced", chars.softwareEnforced);
    return 0;
}
