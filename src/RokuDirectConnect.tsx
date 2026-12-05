import { useState } from "react";
import { registerPlugin } from "@capacitor/core";
import { Radio, Tv, LoaderCircle, CheckCircle2 } from "lucide-react";
import "./roku-direct-connect.css";

type RokuDevice={ip:string;name:string;channelId:string;sebasPlayInstalled:boolean};
type RokuBridge={
 discover:()=>Promise<{devices:RokuDevice[]}>;
 launch:(args:{ip:string;channelId:string;laptopUrl?:string;laptopToken?:string;mediaUrl?:string;mediaTitle?:string})=>Promise<{launched:boolean}>;
 control:(args:{ip:string;key:string})=>Promise<{sent:boolean}>
};
const RokuDiscovery=registerPlugin<RokuBridge>("RokuDiscovery");
type Props={mediaUrl?:string;mediaTitle?:string};
export default function RokuDirectConnect({mediaUrl="",mediaTitle=""}:Props){
 const [devices,setDevices]=useState<RokuDevice[]>([]);
 const [activeDevice,setActiveDevice]=useState<RokuDevice|null>(null);
 const [busy,setBusy]=useState(false);
 const [message,setMessage]=useState("");
 const [error,setError]=useState("");
 async function scan(){
  setBusy(true);setError("");setMessage("Buscando televisores Roku en tu red Wi-Fi…");
  try{
   const result=await RokuDiscovery.discover();
   const list=result.devices||[];setDevices(list);
   const installed=list.filter(x=>x.sebasPlayInstalled);
   if(installed.length)setMessage(mediaUrl?"Selecciona tu Roku para enviar la película.":"SEBAS PLAY está detectado. Selecciona tu Roku para conectarlo.");
   else if(list.length)setMessage(mediaUrl?"Roku detectado. Se intentará abrir SEBAS PLAY y reproducir el video.":"Se detectó tu Roku. Se comprobará el canal SEBAS PLAY al intentar abrirlo.");
   else setMessage("No se detectó ningún Roku. Comprueba que esté encendido y conectado a la misma Wi-Fi.");
  }catch(e){setError(e instanceof Error?e.message:"La búsqueda automática no está disponible en este dispositivo.");setMessage("")}
  finally{setBusy(false)}
 }
 async function sendKey(key:string){
  if(!activeDevice)return;
  setBusy(true);setError("");
  try{await RokuDiscovery.control({ip:activeDevice.ip,key});setMessage("Control enviado a "+activeDevice.name+".");}
  catch(e){setError(e instanceof Error?e.message:"No se pudo controlar Roku.");}
  finally{setBusy(false)}
 }
 async function connect(device:RokuDevice){
  setBusy(true);setError("");
  try{
   const laptopUrl=localStorage.getItem("sebas_laptop_url")||"";
   const laptopToken=localStorage.getItem("sebas_laptop_token")||"";
   let rokuMediaUrl=mediaUrl;
   if(mediaUrl.includes("/media/")&&laptopUrl&&laptopToken){
    const controller=new AbortController();const timeout=window.setTimeout(()=>controller.abort(),3500);
    const baseUrl=laptopUrl.endsWith("/")?laptopUrl.slice(0,-1):laptopUrl;
    try{const response=await fetch(baseUrl+"/api/capabilities",{headers:{Authorization:"Bearer "+laptopToken},signal:controller.signal});if(response.ok){const capabilities=await response.json();if(capabilities?.ffmpeg?.installed===true)rokuMediaUrl=mediaUrl.replace("/media/","/transcode/");}}catch{/* Keep the direct URL when this server does not expose the authenticated FFmpeg capability endpoint. */}finally{window.clearTimeout(timeout)}
   }
   const launchResult=await RokuDiscovery.launch({ip:device.ip,channelId:device.channelId||"dev",laptopUrl,laptopToken,...(mediaUrl?{mediaUrl:rokuMediaUrl,mediaTitle}: {})});
   if(!launchResult?.launched)throw new Error("Roku no confirmó la apertura de SEBAS PLAY. Comprueba que el canal esté instalado y vuelve a intentarlo.");
   setActiveDevice(device);
   setMessage(mediaUrl?"Roku confirmó la apertura. Se está enviando «"+mediaTitle+"» a "+device.name+".":"Roku confirmó la apertura de SEBAS PLAY en "+device.name+". "+(laptopUrl&&laptopToken?"Envié la conexión de tu laptop.":"Conecta primero «Mi laptop» en Android para compartir tu biblioteca."));
  }catch(e){setError(e instanceof Error?e.message:"No se pudo abrir SEBAS PLAY en Roku.");}
  finally{setBusy(false)}
 }
 return <section className="roku-direct-panel">
  <button type="button" onClick={()=>void scan()} disabled={busy} className="roku-direct-trigger"><Radio size={17}/>{busy?<><LoaderCircle size={16}/> Buscando…</>:mediaUrl?"Reproducir en TV":"Conectar directamente a Roku"}</button>
  {message&&<p>{message}</p>}{error&&<p role="alert" className="roku-direct-error">{error}</p>}
  {activeDevice&&mediaUrl&&<div className="roku-direct-controls"><b>Control remoto · {activeDevice.name}</b><div><button type="button" disabled={busy} onClick={()=>void sendKey("Rev")}>−10 s</button><button type="button" disabled={busy} onClick={()=>void sendKey("Play")}>▶ / ⏸</button><button type="button" disabled={busy} onClick={()=>void sendKey("Fwd")}>+10 s</button><button type="button" disabled={busy} onClick={()=>void sendKey("Back")}>Cerrar video</button></div></div>}
  {devices.map(d=><button key={d.ip} type="button" className="roku-direct-device" disabled={busy} onClick={()=>void connect(d)}><Tv size={19}/><span><b>{d.name}</b><small>{d.ip} · {d.sebasPlayInstalled?"SEBAS PLAY detectado":"Comprobar canal SEBAS PLAY"}</small></span><CheckCircle2 size={17}/></button>)}
 </section>
}
