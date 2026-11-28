extends RefCounted
class_name GenesisSeed

const ALGORITHM_VERSION: String = "SEED_V1"
const ALGORITHM_PREFIX: String = "GENESIS"
const INVALID_SEED: int = -1

const SEED_BITS: int = 60
const NOISE_BITS: int = 32

static func derive_seed(master_seed: int, domain: String) -> int:
    var digest := _derive_digest(master_seed, domain)
    if digest.is_empty():
        return INVALID_SEED

    return digest.hex_encode().substr(0, 15).hex_to_int()


static func derive_noise_seed(master_seed: int, domain: String) -> Variant:
    var digest := _derive_digest(master_seed, domain)
    if digest.is_empty():
        return null

    var raw_bits := digest.hex_encode().substr(0, 8).hex_to_int()

    if raw_bits >= 0x80000000:
        raw_bits -= 0x100000000

    return raw_bits


static func _derive_digest(master_seed: int, domain: String) -> PackedByteArray:
    if not _is_valid_domain(domain):
        return PackedByteArray()

    var canonical := "%s|%s|%d|%s" % [
        ALGORITHM_PREFIX,
        ALGORITHM_VERSION,
        master_seed,
        domain
    ]

    var context := HashingContext.new()

    if context.start(HashingContext.HASH_SHA256) != OK:
        push_error("GenesisSeed could not initialize SHA-256.")
        return PackedByteArray()

    if context.update(canonical.to_utf8_buffer()) != OK:
        push_error("GenesisSeed could not update SHA-256.")
        return PackedByteArray()

    var digest: PackedByteArray = context.finish()

    if digest.size() != 32:
        push_error("GenesisSeed received an invalid SHA-256 digest.")
        return PackedByteArray()

    return digest


static func _is_valid_domain(domain: String) -> bool:
    if domain.is_empty() or domain != domain.strip_edges():
        return false

    var first := domain.unicode_at(0)

    if not (first >= 97 and first <= 122):
        return false

    for i in range(domain.length()):
        var character := domain.unicode_at(i)

        var valid := (
            (character >= 97 and character <= 122)
            or (character >= 48 and character <= 57)
            or character == 95
            or character == 45
            or character == 46
        )

        if not valid:
            return false

    return true
