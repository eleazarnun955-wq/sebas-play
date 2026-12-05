export type Mp4ProbeResult = {
  container: string;
  videoCodec: string;
  audioCodec: string;
  videoFourcc: string[];
  audioFourcc: string[];
  inspectedBytes: number;
  complete: boolean;
  note: string;
};

const VIDEO: Record<string,string> = {
  avc1: "H.264 / AVC", avc3: "H.264 / AVC", hvc1: "H.265 / HEVC",
  hev1: "H.265 / HEVC", av01: "AV1", vp09: "VP9", vp08: "VP8",
  mp4v: "MPEG-4 Part 2"
};
const AUDIO: Record<string,string> = {
  mp4a: "AAC / MPEG-4 Audio", "ac-3": "Dolby Digital (AC-3)",
  "ec-3": "Dolby Digital Plus (E-AC-3)", Opus: "Opus", fLaC: "FLAC"
};

function u32(b: Uint8Array, p: number): number {
  return (((b[p] ?? 0) * 0x1000000) + ((b[p + 1] ?? 0) << 16) + ((b[p + 2] ?? 0) << 8) + (b[p + 3] ?? 0)) >>> 0;
}
function fourcc(b: Uint8Array, p: number): string {
  return String.fromCharCode(b[p] ?? 0, b[p + 1] ?? 0, b[p + 2] ?? 0, b[p + 3] ?? 0);
}

/** Reads sample-entry codec identifiers from MP4 stsd boxes; no media payload is decoded. */
export function inspectMp4Header(buffer: ArrayBuffer, complete = false): Mp4ProbeResult {
  const b = new Uint8Array(buffer);
  const video = new Set<string>();
  const audio = new Set<string>();
  let hasFtyp = false;
  let hasMoov = false;
  for (let p = 0; p + 8 <= b.length;) {
    const size32 = u32(b, p);
    const type = fourcc(b, p + 4);
    let header = 8;
    let size = size32;
    if (size32 === 1 && p + 16 <= b.length) {
      const high = u32(b, p + 8);
      const low = u32(b, p + 12);
      size = high * 0x100000000 + low;
      header = 16;
    } else if (size32 === 0) {
      size = b.length - p;
    }
    if (type === "ftyp") hasFtyp = true;
    if (type === "moov") hasMoov = true;
    if (type === "stsd" && p + header + 8 <= b.length) {
      const count = u32(b, p + header + 4);
      let entry = p + header + 8;
      for (let i = 0; i < count && entry + 8 <= b.length && i < 32; i++) {
        const entrySize = u32(b, entry);
        const codec = fourcc(b, entry + 4);
        if (!entrySize || entrySize < 8 || entry + entrySize > b.length) break;
        if (VIDEO[codec]) video.add(codec);
        if (AUDIO[codec]) audio.add(codec);
        entry += entrySize;
      }
    }
    if (!size || size < header) break;
    // Walk top-level boxes safely. Nested stsd boxes are found by a bounded byte scan below.
    if (size > b.length - p) break;
    p += size;
  }
  // A moov box may appear after a large mdat box. Detect a complete box header
  // anywhere in the inspected range instead of assuming all top-level boxes fit.
  for (let p = 4; p + 8 <= b.length; p++) {
    const type = fourcc(b, p);
    if (type !== "ftyp" && type !== "moov") continue;
    const boxStart = p - 4;
    const boxSize = u32(b, boxStart);
    if (boxSize >= 8 && boxStart + boxSize <= b.length) {
      if (type === "ftyp") hasFtyp = true;
      if (type === "moov") hasMoov = true;
    }
  }
  // stsd is nested inside moov/trak/mdia/minf/stbl. Scan for its marker and parse its entries.
  for (let p = 4; p + 16 <= b.length; p++) {
    if (fourcc(b, p) !== "stsd") continue;
    const boxStart = p - 4;
    const boxSize = u32(b, boxStart);
    if (boxSize < 16 || boxStart + boxSize > b.length) continue;
    const count = u32(b, p + 8);
    let entry = p + 12;
    for (let i = 0; i < count && entry + 8 <= Math.min(b.length, boxStart + boxSize) && i < 32; i++) {
      const entrySize = u32(b, entry);
      const codec = fourcc(b, entry + 4);
      if (!entrySize || entrySize < 8 || entry + entrySize > Math.min(b.length, boxStart + boxSize)) break;
      if (VIDEO[codec]) video.add(codec);
      if (AUDIO[codec]) audio.add(codec);
      entry += entrySize;
    }
  }
  const videoFourcc = [...video];
  const audioFourcc = [...audio];
  const videoCodec = videoFourcc.length ? videoFourcc.map(x => VIDEO[x]).join(", ") : "No identificado";
  const audioCodec = audioFourcc.length ? audioFourcc.map(x => AUDIO[x]).join(", ") : "No identificado";
  const note = !hasFtyp
    ? "No se encontró la firma ftyp al inicio. Verifica que el servidor haya entregado el comienzo del archivo MP4."
    : !hasMoov
      ? "Se reconoce la firma MP4, pero no se encontró moov en los primeros bytes. El índice puede estar al final; se necesita una segunda lectura por rangos."
      : videoFourcc.length
        ? "Se leyó una etiqueta de códec de una tabla stsd. Aún falta validar perfil, nivel, bit depth y capacidades del modelo Roku."
        : "Se reconoce MP4, pero no se encontró una etiqueta de video conocida en stsd dentro del fragmento.";
  return { container: hasFtyp ? "MP4" : "No confirmado", videoCodec, audioCodec, videoFourcc, audioFourcc, inspectedBytes: b.byteLength, complete, note };
}
