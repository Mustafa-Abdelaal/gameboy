"""Reading a cooked UE5 package as it sits in an IoStore container (retoc unpack): names and header size."""
import struct


def read(path):
    """In chunks: one big read from the Windows drive can fail with "cannot allocate memory"."""
    with open(path, 'rb', buffering=0) as f:
        return b''.join(iter(lambda: f.read(1 << 20), b''))


class Package:
    def __init__(self, path):
        self.b = read(path)
        self.header_size = struct.unpack_from('<I', self.b, 4)[0]
        count, size = struct.unpack_from('<2I', self.b, 44)
        heads = 44 + 16 + 8 * count          # count, bytes, hash version, one hash per name
        pos = heads + 2 * count
        self.names = []
        for i in range(count):
            h = struct.unpack_from('>H', self.b, heads + 2 * i)[0]
            n = h & 0x7fff
            if h & 0x8000:                   # UTF-16 name, aligned to 2
                pos += pos & 1
                self.names.append(self.b[pos:pos + 2 * n].decode('utf-16le'))
                pos += 2 * n
            else:
                self.names.append(self.b[pos:pos + n].decode('latin-1'))
                pos += n
