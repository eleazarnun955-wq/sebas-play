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
  mp4a: "AAC (o MPEG-4 Audio)", "ac-3": "Dolby Digital (AC-3)",
  "ec-3": "Dolby Digital Plus (E-AC-3)", Opus: "Opus", fLaC: "FLAC"
};

export function inspectMp4Header(buffer: ArrayBuffer, complete = false): Mp4ProbeResult {
  const bytes = new Uint8Array(buffer);
  const text = new TextDecoder("latin1").decode(bytes);
  const hasFtyp = text.includes("ftyp");
  const videoFourcc = Object.keys(VIDEO).filter(code => text.includes(code));
  const audioFourcc = Object.keys(AUDIO).filter(code => text.includes(code));
  const videoCodec = videoFourcc.length ? videoFourcc.map(code => VIDEO[code]).join(", ") : "No identificado en el fragmento";
  const audioCodec = audioFourcc.length ? audioFourcc.map(code => AUDIO[code]).join(", ") : "No identificado en el fragmento";
  const moovSeen = text.includes("moov");
  const note = !hasFtyp
    ? "No se encontró la firma MP4 en los primeros bytes. El archivo podría no ser MP4 o el servidor no entregó el inicio del archivo."
    : !moovSeen
      ? "Se reconoció MP4, pero no apareció el índice moov en el fragmento leído. Los códecs pueden estar al final del archivo; hace falta una lectura completa o soporte de búsqueda por rangos."
      : videoFourcc.length
        ? "Se identificaron etiquetas de códec en el índice MP4. Confirma el perfil y nivel para determinar compatibilidad exacta con Roku."
        : "Se reconoció el contenedor MP4, pero no se identificó el códec de video en este fragmento.";
  return {
    container: hasFtyp ? "MP4" : "No confirmado",
    videoCodec,
    audioCodec,
    videoFourcc,
    audioFourcc,
    inspectedBytes: bytes.byteLength,
    complete,
    note
  };
}
