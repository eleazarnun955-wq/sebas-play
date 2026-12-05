import { useEffect, useRef, useState } from "react";
import { isNativeVlcAvailable, openNativeVlc } from "./lib/vlc-player";
import { inspectMp4Header, type Mp4ProbeResult } from "./lib/mp4-probe";
import { HardDrive, Link2, RefreshCw, Play, X, Wifi, WifiOff } from "lucide-react";

type LaptopItem = { id:string; title:string; file:string; size_bytes:number; mime_type:string; stream_url:string };

const card:React.CSSProperties={background:"#17243a",border:"1px solid #2b3d58",borderRadius:16,padding:16,color:"#f4f7fb"};
const field:React.CSSProperties={width:"100%",boxSizing:"border-box",padding:"12px 14px",borderRadius:10,border:"1px solid #42536d",background:"#0d1728",color:"#fff",fontSize:15,marginTop:7};
const action:React.CSSProperties={border:0,borderRadius:10,padding:"12px 15px",background:"#20a4a0",color:"#fff",fontWeight:700,fontSize:14,display:"inline-flex",alignItems:"center",gap:8};

export default function LaptopConnection({onClose,onLibraryChange}:{onClose:()=>void;onLibraryChange?:(items:LaptopItem[],connected:boolean)=>void}){
 const [url,setUrl]=useState(()=>localStorage.getItem("sebas_laptop_url")||"");
 const [token,setToken]=useState(()=>localStorage.getItem("sebas_laptop_token")||"");
 const [items,setItems]=useState<LaptopItem[]>([]);
 const [busy,setBusy]=useState(false);
 const [connected,setConnected]=useState(false);
 const [error,setError]=useState("");
 const [playing,setPlaying]=useState<LaptopItem|null>(null);
 const [probeBusy,setProbeBusy]=useState(false);
 const [probeResult,setProbeResult]=useState<Mp4ProbeResult|null>(null);
 const requestSequence=useRef(0);

 async function connect(){
  const requestId=++requestSequence.current;
  let base=url.trim().replace(/\/+$/,"");
  if(!/^https?:\/\//i.test(base)||!token.trim()){setError("Escribe una dirección http:// o https:// y el token privado de tu laptop.");return}
  base=base.replace(/\/(api\/catalog|health)$/i,"");
  setBusy(true);setError("");
  const controller=new AbortController();
  const timeout=window.setTimeout(()=>controller.abort(),15000);
  try{
   const health=await fetch(base+"/health",{method:"GET",headers:{Accept:"application/json"},cache:"no-store",mode:"cors",credentials:"omit",signal:controller.signal});
   if(!health.ok)throw new Error("La dirección respondió con HTTP "+health.status+". Comprueba que sea la dirección base del servidor SEBAS PLAY.");
   if(requestId!==requestSequence.current)return;
   const healthData=await health.json();
   if(requestId!==requestSequence.current)return;
   if(!healthData.ok)throw new Error("El servidor respondió, pero no se identificó como SEBAS PLAY.");
   const response=await fetch(base+"/api/catalog",{method:"GET",headers:{Accept:"application/json",Authorization:"Bearer "+token.trim()},cache:"no-store",mode:"cors",credentials:"omit",signal:controller.signal});
   if(requestId!==requestSequence.current)return;
   const raw=await response.text();
   if(requestId!==requestSequence.current)return;
   let data:any={};try{data=raw?JSON.parse(raw):{}}catch{throw new Error("El servidor no devolvió una respuesta JSON válida.")}
   if(response.status===401)throw new Error("TOKEN INCORRECTO: usa el contenido exacto de SEBAS-PLAY-ACCESS-TOKEN.txt de esa laptop.");
   if(response.status===404)throw new Error("RUTA NO ENCONTRADA: escribe la dirección base del servidor, sin /health ni /api/catalog.");
   if(!response.ok)throw new Error(data.error||("Error HTTP "+response.status));
   const list=(data.items||[]) as LaptopItem[];
   setItems(list);onLibraryChange?.(list,true);setConnected(true);
   localStorage.setItem("sebas_laptop_url",base);
   localStorage.setItem("sebas_laptop_token",token.trim());
   setUrl(base);setError("");
  }catch(e){
   if(requestId!==requestSequence.current)return;
   setConnected(false);
   if(e instanceof Error&&e.name==="AbortError")setError("La laptop no respondió en 15 segundos. Revisa el túnel HTTPS o la conexión Wi-Fi.");
   else if(e instanceof TypeError)setError("Android no pudo abrir la dirección. Usa la IP local y el mismo Wi-Fi, o una URL HTTPS de Cloudflare. Esta APK habilitará HTTP local.");
   else setError(e instanceof Error?e.message:"No se pudo conectar con la laptop.");
  }finally{window.clearTimeout(timeout);if(requestId===requestSequence.current)setBusy(false)}
 }
 async function diagnose(item:LaptopItem){
  setProbeBusy(true);setProbeResult(null);setError("");
  try{
   const headers={Authorization:"Bearer "+token.trim(),Range:"bytes=0-8388607",Accept:"video/mp4,application/octet-stream"};
   const response=await fetch(item.stream_url,{headers,cache:"no-store",mode:"cors",credentials:"omit"});
   if(response.status!==206){await response.body?.cancel();throw new Error(response.status===200?"El servidor no confirmó lectura por rangos (HTTP 206). Para evitar descargar una película completa, el diagnóstico se detuvo.":"No se pudo leer el encabezado del video (HTTP "+response.status+").");}
   const firstBuffer=await response.arrayBuffer();
   let result=inspectMp4Header(firstBuffer,false);
   // Many MP4 files store moov at the end. If Content-Range is exposed by CORS,
   // inspect only the final 8 MiB as a second bounded request.
   const contentRange=response.headers.get("Content-Range")||"";
   const totalMatch=contentRange.match(/\/(\d+)$/);
   // size_bytes comes from the existing authenticated catalog; do not depend on
   // Content-Range being exposed by a proxy or an older laptop server.
   const totalBytes=Number(item.size_bytes)|| (totalMatch?Number(totalMatch[1]):0);
   if(totalBytes>firstBuffer.byteLength&&(!result.videoFourcc.length||!result.note.includes("perfil"))){
    const tailStart=Math.max(0,totalBytes-8388608);
    const tail=await fetch(item.stream_url,{headers:{...headers,Range:"bytes="+tailStart+"-"+(totalBytes-1)},cache:"no-store",mode:"cors",credentials:"omit"});
    if(tail.status===206){
     const tailBuffer=await tail.arrayBuffer();
     const tailResult=inspectMp4Header(tailBuffer,false);
     const videoFourcc=[...new Set([...result.videoFourcc,...tailResult.videoFourcc])];
     const audioFourcc=[...new Set([...result.audioFourcc,...tailResult.audioFourcc])];
     const videoNames:Record<string,string>={avc1:"H.264 / AVC",avc3:"H.264 / AVC",hvc1:"H.265 / HEVC",hev1:"H.265 / HEVC",av01:"AV1",vp09:"VP9",vp08:"VP8",mp4v:"MPEG-4 Part 2"};
     const audioNames:Record<string,string>={mp4a:"AAC / MPEG-4 Audio","ac-3":"Dolby Digital (AC-3)","ec-3":"Dolby Digital Plus (E-AC-3)",Opus:"Opus",fLaC:"FLAC"};
     result={...result,videoFourcc,audioFourcc,videoCodec:videoFourcc.length?videoFourcc.map(x=>videoNames[x]||x).join(", "):result.videoCodec,audioCodec:audioFourcc.length?audioFourcc.map(x=>audioNames[x]||x).join(", "):result.audioCodec,inspectedBytes:firstBuffer.byteLength+tailBuffer.byteLength,note:videoFourcc.length?"Se inspeccionaron el inicio y el final del MP4. Se identificó la etiqueta de códec; aún falta validar perfil, nivel, bit depth y compatibilidad exacta con Roku.":"Se inspeccionaron hasta 8 MiB del inicio y 8 MiB del final, pero no se identificó una etiqueta de video conocida. Puede requerirse revisar el archivo con un analizador más completo."};
    }else{
     result={...result,note:result.note+" El servidor no permitió la segunda lectura por rangos (HTTP "+tail.status+")."};
    }
   }else if(!totalBytes){
    result={...result,note:result.note+" El catálogo no informó el tamaño del archivo; no se pudo calcular una lectura segura del final."};
   }
   setProbeResult(result);
  }catch(e){setError(e instanceof Error?e.message:"No se pudo analizar el MP4. Revisa que el servidor permita solicitudes Range y que CORS exponga Content-Range.");}
  finally{setProbeBusy(false)}
 }
 function disconnect(){requestSequence.current++;setBusy(false);setConnected(false);setItems([]);onLibraryChange?.([],false);setPlaying(null);setProbeResult(null);setToken("");localStorage.removeItem("sebas_laptop_token");setError("")}
 function bytes(n:number){if(!Number.isFinite(n))return "";const u=["B","KB","MB","GB"];let v=n,i=0;while(v>=1024&&i<u.length-1){v/=1024;i++}return v.toFixed(i?1:0)+" "+u[i]}
 useEffect(()=>{const requestId=++requestSequence.current;const savedUrl=localStorage.getItem("sebas_laptop_url");const savedToken=localStorage.getItem("sebas_laptop_token");if(savedUrl&&savedToken)void (async()=>{try{const controller=new AbortController();const timeout=window.setTimeout(()=>controller.abort(),12000);try{const health=await fetch(savedUrl+"/health",{cache:"no-store",mode:"cors",credentials:"omit",signal:controller.signal});if(requestId!==requestSequence.current||!health.ok)return;const status=await health.json();if(requestId!==requestSequence.current||!status.ok)return;const r=await fetch(savedUrl+"/api/catalog",{headers:{Accept:"application/json",Authorization:"Bearer "+savedToken},cache:"no-store",mode:"cors",credentials:"omit",signal:controller.signal});if(requestId!==requestSequence.current||!r.ok)return;const d=await r.json();if(requestId!==requestSequence.current)return;setItems((d.items||[]) as LaptopItem[]);onLibraryChange?.((d.items||[]) as LaptopItem[],true);setConnected(true)}finally{window.clearTimeout(timeout)}}catch{/* La laptop puede estar apagada o fuera de línea. */}})();return()=>{requestSequence.current++}},[]);
 return <section style={{position:"fixed",inset:0,zIndex:10000,background:"#080e19f5",color:"#f4f7fb",overflowY:"auto",padding:"max(18px,env(safe-area-inset-top)) 16px 28px"}}>
  <div style={{maxWidth:760,margin:"0 auto"}}>
   <header style={{display:"flex",alignItems:"center",justifyContent:"space-between",gap:12,marginBottom:18}}>
    <div style={{display:"flex",alignItems:"center",gap:12}}><span style={{...card,padding:12,color:"#65d8d1"}}><HardDrive size={24}/></span><div><small style={{color:"#65d8d1",letterSpacing:1}}>BIBLIOTECA PERSONAL</small><h2 style={{margin:"3px 0",fontSize:22}}>Conectar laptop</h2></div></div>
    <button onClick={onClose} aria-label="Cerrar" style={{...action,background:"#26354b",padding:10}}><X size={20}/></button>
   </header>
   <div style={card}>
    <div style={{display:"flex",alignItems:"center",gap:8,marginBottom:14,color:connected?"#6ee7a8":"#a9b7ca"}}>{connected?<Wifi size={18}/>:<WifiOff size={18}/>}<b>{connected?"Laptop conectada":"Conecta tu servidor SEBAS PLAY"}</b></div>
    <label style={{display:"block",fontSize:13,color:"#c1cddd"}}>Dirección de la laptop (Wi-Fi o enlace HTTPS remoto)
     <input style={field} value={url} onChange={e=>setUrl(e.target.value)} placeholder="http://192.168.1.15:8787 o https://....trycloudflare.com" autoCapitalize="none" autoCorrect="off"/>
    </label>
    <label style={{display:"block",fontSize:13,color:"#c1cddd",marginTop:13}}>Token privado de la laptop
     <input style={field} type="password" value={token} onChange={e=>setToken(e.target.value)} placeholder="Pega el token privado de SEBAS-PLAY-ACCESS-TOKEN.txt" autoComplete="off"/>
    </label>
    <div style={{display:"flex",gap:9,flexWrap:"wrap",marginTop:16}}>
     <button style={action} onClick={()=>void connect()} disabled={busy}>{busy?<RefreshCw size={16}/>:<Link2 size={16}/>} {busy?"Conectando…":connected?"Actualizar biblioteca":"Conectar con laptop"}</button>
     {connected&&<button style={{...action,background:"#34445c"}} onClick={disconnect}>Desconectar</button>}
    </div>
    <p style={{color:"#9eacc0",fontSize:12,lineHeight:1.5,marginBottom:0}}>En casa usa la dirección local que muestra la laptop. Fuera de casa usa la dirección HTTPS que genera el acceso remoto. El token se guarda solamente en este dispositivo; no lo envíes por chat.</p>
   </div>
   {error&&<div style={{...card,marginTop:12,borderColor:"#9b4545",color:"#ffb4b4"}}>{error}</div>}
   <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",margin:"22px 2px 12px"}}><h3 style={{margin:0}}>Mis películas y videos</h3><span style={{color:"#9eacc0",fontSize:13}}>{items.length} archivos</span></div>
   {!connected?<div style={{...card,textAlign:"center",color:"#a9b7ca"}}>Conecta la laptop para ver aquí tu biblioteca.</div>:items.length===0?<div style={{...card,textAlign:"center",color:"#a9b7ca"}}>No se encontraron videos compatibles. Revisa la carpeta seleccionada en la laptop.</div>:<div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(210px,1fr))",gap:12}}>{items.map(item=><article key={item.id} style={card}><div style={{height:105,borderRadius:10,background:"linear-gradient(135deg,#263b58,#101a2b)",display:"grid",placeItems:"center",color:"#65d8d1"}}><Play size={34}/></div><b style={{display:"block",marginTop:11,overflowWrap:"anywhere"}}>{item.title}</b><small style={{display:"block",color:"#9eacc0",margin:"5px 0 12px"}}>{bytes(item.size_bytes)} · {item.mime_type}</small><button style={{...action,width:"100%",justifyContent:"center"}} onClick={()=>setPlaying(item)}><Play size={16} fill="currentColor"/> Reproducir</button></article>)}</div>}
   {playing&&<div style={{...card,marginTop:18}}>
    <div style={{display:"flex",justifyContent:"space-between",gap:12,alignItems:"center",marginBottom:10}}><b>{playing.title}</b><button onClick={()=>{setPlaying(null);setProbeResult(null)}} style={{...action,background:"#34445c",padding:8}}><X size={17}/></button></div>
    <button style={{...action,width:"100%",justifyContent:"center",background:"#52658a",marginBottom:12}} disabled={probeBusy} onClick={()=>void diagnose(playing)}>{probeBusy?<RefreshCw size={16}/>:<HardDrive size={16}/>} {probeBusy?"Analizando encabezado…":"Diagnosticar códecs MP4"}</button>
    {probeResult&&<div style={{border:"1px solid #3b526e",borderRadius:12,padding:13,marginBottom:12,fontSize:13,lineHeight:1.55}}><b style={{color:"#65d8d1"}}>Diagnóstico del archivo</b><div>Contenedor: {probeResult.container}</div><div>Video: {probeResult.videoCodec}</div><div>Audio: {probeResult.audioCodec}</div><div>Datos inspeccionados: {bytes(probeResult.inspectedBytes)}</div><small style={{display:"block",color:"#b7c5d8",marginTop:7}}>{probeResult.note}</small></div>}
    {isNativeVlcAvailable()?<button style={{...action,width:"100%",justifyContent:"center"}} onClick={()=>void openNativeVlc(playing.stream_url,playing.title).catch(e=>setError(e instanceof Error?e.message:"No se pudo iniciar el reproductor VLC."))}><Play size={17} fill="currentColor"/> Reproducir con VLC</button>:<video key={playing.stream_url} src={playing.stream_url} controls autoPlay playsInline style={{width:"100%",maxHeight:"65vh",background:"#000",borderRadius:10}} onError={()=>setError("No se pudo reproducir este formato. Prueba con MP4 H.264/AAC.")}>Tu dispositivo no puede reproducir este video.</video>}
    <small style={{display:"block",color:"#9eacc0",marginTop:10}}>El análisis solicita como máximo los primeros 8 MB mediante HTTP Range; no descarga la película completa ni modifica el servidor.</small>
   </div>}
  </div>
 </section>
}
