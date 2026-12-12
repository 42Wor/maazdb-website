export const PROTOCOL = {
  version: '2.1',
  transport: 'TLS 1.3',
  tlsLibrary: 'rustls',
  tcpNoDelay: true,
  handshakeNonceBytes: 32,
  pageNonceBytes: 12,
  authDigest: 'HMAC-SHA256',
  passwordKdf: 'Argon2id',
  maxPayloadBytes: 10 * 1024 * 1024,
  headerBytes: 8,
} as const;

export interface FrameField {
  offset: number;
  size: number;
  name: string;
  type: string;
  endian: '—' | 'BE';
  description: string;
}

export const FRAME_FIELDS: readonly FrameField[] = [
  { offset: 0, size: 1, name: 'ptype',       type: 'u8',  endian: '—',  description: 'Message type. See ptype table.' },
  { offset: 1, size: 1, name: 'flags',       type: 'u8',  endian: '—',  description: 'Bitfield. See flags table.' },
  { offset: 2, size: 2, name: 'req_id',      type: 'u16', endian: 'BE', description: 'Request correlation id.' },
  { offset: 4, size: 4, name: 'payload_len', type: 'u32', endian: 'BE', description: 'Payload bytes. Strict 10 MB maximum.' },
];

export type FlagStatus = 'active' | 'reserved';

export interface FlagDef {
  bit: number;
  name: string;
  status: FlagStatus;
  description: string;
}

export const FLAGS: readonly FlagDef[] = [
  { bit: 0x01, name: 'FLAG_COMPRESSED', status: 'reserved', description: 'Reserved in the protocol header. No Zstd/LZ4 compression is active in v13.6.0.' },
  { bit: 0x02, name: 'FLAG_EARLY_DATA', status: 'active',   description: '0-RTT read-only opt-in. Server enforces via is_mutating().' },
  { bit: 0x04, name: 'FLAG_LAST_CHUNK', status: 'reserved', description: 'Reserved.' },
];

export interface PtypeDef {
  code: number;
  name: string;
  direction: 'S→C' | 'C→S';
  description: string;
}

export const PTYPES: readonly PtypeDef[] = [
  { code: 0x10, name: 'CHALLENGE_REQ',  direction: 'S→C', description: 'Server sends 32-byte random nonce.' },
  { code: 0x11, name: 'CHALLENGE_RESP', direction: 'C→S', description: 'username\\0password\\0driver_id\\0hmac_sha256_hex' },
  { code: 0x12, name: 'AUTH_OK',        direction: 'S→C', description: 'Handshake accepted.' },
  { code: 0x13, name: 'AUTH_ERR',       direction: 'S→C', description: 'Handshake rejected.' },
  { code: 0x20, name: 'QUERY',          direction: 'C→S', description: 'SQL query frame.' },
  { code: 0x02, name: 'MSG',            direction: 'C→S', description: 'Message frame.' },
  { code: 0x03, name: 'DATA',           direction: 'S→C', description: 'Result data frame.' },
];

export interface HandshakeStep {
  step: number;
  from: 'server' | 'client';
  ptype: number;
  payload: string;
}

export const HANDSHAKE: readonly HandshakeStep[] = [
  { step: 1, from: 'server', ptype: 0x10, payload: '32-byte random nonce' },
  { step: 2, from: 'client', ptype: 0x11, payload: 'username\\0password\\0driver_id\\0hmac_sha256_hex' },
  { step: 3, from: 'server', ptype: 0x12, payload: 'AUTH_OK — or 0x13 AUTH_ERR' },
];