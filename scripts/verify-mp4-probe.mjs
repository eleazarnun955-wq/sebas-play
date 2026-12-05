import assert from "node:assert/strict";
import { inspectMp4Header } from "../src/lib/mp4-probe.ts";

function box(type, payload = Buffer.alloc(0)) {
  const header = Buffer.alloc(8);
  header.writeUInt32BE(8 + payload.length, 0);
  header.write(type, 4, 4, "ascii");
  return Buffer.concat([header, payload]);
}
function sampleDescription(codec) {
  const entry = box(codec);
  const count = Buffer.alloc(4);
  count.writeUInt32BE(1);
  return box("stsd", Buffer.concat([Buffer.alloc(4), count, entry]));
}
const ftyp = box("ftyp", Buffer.from("isom0000", "ascii"));
const moov = box("moov", sampleDescription("avc1"));
const head = Buffer.concat([ftyp, box("mdat", Buffer.alloc(24))]);
const tail = moov;
const headResult = inspectMp4Header(head.buffer.slice(head.byteOffset, head.byteOffset + head.byteLength));
assert.equal(headResult.container, "MP4");
assert.deepEqual(headResult.videoFourcc, []);
const tailResult = inspectMp4Header(tail.buffer.slice(tail.byteOffset, tail.byteOffset + tail.byteLength));
assert.deepEqual(tailResult.videoFourcc, ["avc1"]);
assert.equal(tailResult.videoCodec, "H.264 / AVC");
console.log("PASS: MP4 probe recognizes ftyp and reads an H.264 stsd entry from a tail range.");
