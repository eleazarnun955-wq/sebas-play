import fs from "node:fs";
import path from "node:path";

const appDir = path.resolve("android/app");
const javaRoot = path.join(appDir, "src/main/java");
const manifestPath = path.join(appDir, "src/main/AndroidManifest.xml");
if (!fs.existsSync(manifestPath) || !fs.existsSync(javaRoot)) throw new Error("Primero genera y sincroniza el proyecto Android.");

function walk(dir) {
  for (const entry of fs.readdirSync(dir, {withFileTypes:true})) {
    const full=path.join(dir,entry.name);
    if(entry.isDirectory()){const found=walk(full);if(found)return found;}
    else if(entry.name==="MainActivity.java")return full;
  }
}
const mainPath=walk(javaRoot);
if(!mainPath)throw new Error("No se encontró MainActivity.java.");
let main=fs.readFileSync(mainPath,"utf8");
const pkg=main.match(/^package\s+([\w.]+);/m)?.[1];
if(!pkg)throw new Error("No se pudo detectar el paquete Android.");
const dir=path.dirname(mainPath);
if(!main.includes("RokuDiscoveryPlugin")){
 main=main.replace(/^(package\s+[\w.]+;\s*)/m,"$1\nimport "+pkg+".RokuDiscoveryPlugin;\n");
 const onCreate=/(public\s+void\s+onCreate\s*\(\s*(?:android\.os\.)?Bundle\s+(\w+)\s*\)\s*\{)/;
 if(onCreate.test(main)){
  main=main.replace(onCreate,"$1\n        registerPlugin(RokuDiscoveryPlugin.class);");
 }else{
  main=main.replace(/(public\s+class\s+MainActivity\s+extends\s+BridgeActivity\s*\{)/,"$1\n    @Override public void onCreate(android.os.Bundle state) {\n        registerPlugin(RokuDiscoveryPlugin.class);\n        super.onCreate(state);\n    }");
 }
 fs.writeFileSync(mainPath,main);
}
const java = String.raw`package ${pkg};

import android.content.Context;
import android.net.wifi.WifiManager;
import com.getcapacitor.Plugin;
import com.getcapacitor.JSObject;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import org.json.JSONArray;
import org.json.JSONObject;
import java.io.ByteArrayOutputStream;
import java.net.DatagramPacket;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.MulticastSocket;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.CompletionService;
import java.util.concurrent.ExecutorCompletionService;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@CapacitorPlugin(name = "RokuDiscovery")
public class RokuDiscoveryPlugin extends Plugin {
 private final ExecutorService worker=Executors.newSingleThreadExecutor();
 @PluginMethod public void discover(PluginCall call){
  worker.execute(()->{
   WifiManager wifi=(WifiManager)getContext().getApplicationContext().getSystemService(Context.WIFI_SERVICE);
   WifiManager.MulticastLock lock=null;
   JSONArray found=new JSONArray();
   try{
    if(wifi!=null){lock=wifi.createMulticastLock("SebasPlayRokuDiscovery");lock.setReferenceCounted(false);lock.acquire();}
    Map<String,String> devices=new LinkedHashMap<>();
    try(MulticastSocket socket=new MulticastSocket(null)){
     socket.setReuseAddress(true);socket.bind(new InetSocketAddress(0));socket.setSoTimeout(450);
     byte[] request=("M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\nMX: 2\r\nST: roku:ecp\r\n\r\n").getBytes(StandardCharsets.US_ASCII);
     DatagramPacket packet=new DatagramPacket(request,request.length,InetAddress.getByName("239.255.255.250"),1900);
     socket.send(packet);
     long until=System.currentTimeMillis()+4500;
     while(System.currentTimeMillis()<until){
      try{
       byte[] buf=new byte[8192];DatagramPacket reply=new DatagramPacket(buf,buf.length);socket.receive(reply);
       String headers=new String(reply.getData(),0,reply.getLength(),StandardCharsets.UTF_8);
       Matcher m=Pattern.compile("(?im)^LOCATION:\\s*(http://[^\\r\\n]+)").matcher(headers);
       if(m.find()){String location=m.group(1).trim();String host=new URL(location).getHost();if(host!=null&&!host.isEmpty())devices.put(host,location);}
      }catch(java.net.SocketTimeoutException timeout){continue;}
     }
    }
    // Some Wi-Fi routers suppress multicast replies. Fall back to a bounded scan
    // of the phone's own Wi-Fi subnet so discovery still works on those networks.
    if(devices.isEmpty()) discoverBySubnet(wifi, devices);
    for(Map.Entry<String,String> entry:devices.entrySet()){
     String info="";String apps="";
     try{info=httpGet(entry.getValue().replaceAll("/+$","")+"/query/device-info");}catch(Exception ignored){}
     try{apps=httpGet(entry.getValue().replaceAll("/+$","")+"/query/apps");}catch(Exception ignored){}
     String name=xmlTag(info,"user-device-name");
     if(name.isEmpty())name=xmlTag(info,"friendly-device-name");
     if(name.isEmpty())name="Roku "+entry.getKey();
     String channelId="";
     Matcher app=Pattern.compile("(?is)<app\\b[^>]*id=\"([^\"]+)\"[^>]*>(.*?)</app>").matcher(apps);
     while(app.find()){
      String title=app.group(2).replaceAll("<[^>]+>","").trim().replace("&amp;","&");
      if(title.toUpperCase().contains("SEBAS PLAY")){channelId=app.group(1);break;}
     }
     boolean installed=!channelId.isEmpty();
     // Roku developer-mode sideloads use the ECP channel id "dev".
     // Try it when the app list omits the sideloaded channel; the launch response confirms success.
     if(channelId.isEmpty())channelId="dev";
     JSONObject row=new JSONObject();row.put("ip",entry.getKey());row.put("name",name);row.put("channelId",channelId);row.put("sebasPlayInstalled",installed);found.put(row);
    }
    JSObject result=new JSObject();result.put("devices",found);call.resolve(result);
   }catch(Exception e){call.reject("No se pudieron buscar dispositivos Roku en la red local: "+e.getMessage(),e);}
   finally{if(lock!=null&&lock.isHeld())lock.release();}
  });
 }
 @PluginMethod public void launch(PluginCall call){
  String ip=call.getString("ip");
  final String channelIdValue=call.getString("channelId","dev");
  final String channelId=(channelIdValue==null||channelIdValue.trim().isEmpty())?"dev":channelIdValue;
  if(ip==null||ip.trim().isEmpty()){call.reject("No se recibió la dirección del Roku.");return;}
  worker.execute(()->{
   try{
    String path="http://"+ip+":8060/launch/"+URLEncoder.encode(channelId,"UTF-8");
    String contentId=call.getString("contentId","");String mediaType=call.getString("mediaType","");
    String laptopUrl=call.getString("laptopUrl","");String laptopToken=call.getString("laptopToken","");
    String separator="?";
    if(!contentId.isEmpty()){path+=separator+"contentId="+URLEncoder.encode(contentId,"UTF-8")+"&mediaType="+URLEncoder.encode(mediaType,"UTF-8");separator="&";}
    if(!laptopUrl.isEmpty()) {path+=separator+"laptopUrl="+URLEncoder.encode(laptopUrl,"UTF-8");separator="&";}
    if(!laptopToken.isEmpty())path+=separator+"laptopToken="+URLEncoder.encode(laptopToken,"UTF-8");
    String mediaUrl=call.getString("mediaUrl","");String mediaTitle=call.getString("mediaTitle","");
    if(!mediaUrl.isEmpty()){path+=separator+"mediaUrl="+URLEncoder.encode(mediaUrl,"UTF-8");separator="&";}
    if(!mediaTitle.isEmpty())path+=separator+"mediaTitle="+URLEncoder.encode(mediaTitle,"UTF-8");
    HttpURLConnection c=(HttpURLConnection)new URL(path).openConnection();c.setRequestMethod("POST");c.setConnectTimeout(5000);c.setReadTimeout(7000);int status=c.getResponseCode();c.disconnect();
    if(status>=200&&status<300){JSObject result=new JSObject();result.put("launched",true);result.put("channelId",channelId);call.resolve(result);}else{call.reject("Roku respondió HTTP "+status+" al abrir SEBAS PLAY. Comprueba que el canal esté instalado.");}
   }catch(Exception e){call.reject("No se pudo abrir SEBAS PLAY en Roku: "+e.getMessage(),e);}
  });
 }
 @PluginMethod public void control(PluginCall call){
  String ip=call.getString("ip");String key=call.getString("key");
  if(ip==null||ip.trim().isEmpty()){call.reject("No se recibió la dirección del Roku.");return;}
  if(!java.util.Arrays.asList("Play","Pause","Rev","Fwd","Back").contains(key)){call.reject("Control de Roku no permitido.");return;}
  worker.execute(()->{
   HttpURLConnection c=null;
   try{
    c=(HttpURLConnection)new URL("http://"+ip+":8060/keypress/"+key).openConnection();
    c.setRequestMethod("POST");c.setConnectTimeout(3500);c.setReadTimeout(3500);
    int status=c.getResponseCode();
    if(status>=200&&status<300){JSObject result=new JSObject();result.put("sent",true);call.resolve(result);}
    else call.reject("Roku respondió HTTP "+status+" al control.");
   }catch(Exception e){call.reject("No se pudo enviar el control a Roku: "+e.getMessage(),e);}
   finally{if(c!=null)c.disconnect();}
  });
 }

 private static final class ProbeResult {
  final String ip;
  ProbeResult(String value){ip=value;}
 }
 private static int littleEndianToNetworkOrder(int value){
  return ((value & 0xff) << 24) | (((value >>> 8) & 0xff) << 16) | (((value >>> 16) & 0xff) << 8) | ((value >>> 24) & 0xff);
 }
 private static String formatIpv4(int value){
  return ((value >>> 24) & 0xff)+"."+((value >>> 16) & 0xff)+"."+((value >>> 8) & 0xff)+"."+(value & 0xff);
 }
 private static String probeDeviceInfo(String ip){
  HttpURLConnection c=null;
  try{
   c=(HttpURLConnection)new URL("http://"+ip+":8060/query/device-info").openConnection();
   c.setRequestMethod("GET");c.setConnectTimeout(450);c.setReadTimeout(450);
   if(c.getResponseCode()!=200)return null;
   try(java.io.InputStream in=c.getInputStream();ByteArrayOutputStream out=new ByteArrayOutputStream()){
    byte[] b=new byte[2048];int n;while((n=in.read(b))>0)out.write(b,0,n);
    String body=out.toString("UTF-8");
    return body.toLowerCase().contains("<device-info")?ip:null;
   }
  }catch(Exception ignored){return null;}
  finally{if(c!=null)c.disconnect();}
 }
 private void discoverBySubnet(WifiManager wifi, Map<String,String> devices){
  if(wifi==null)return;
  ExecutorService scanPool=null;
  try{
   android.net.DhcpInfo dhcp=wifi.getDhcpInfo();
   if(dhcp==null||dhcp.ipAddress==0||dhcp.netmask==0)return;
   int local=littleEndianToNetworkOrder(dhcp.ipAddress);
   int mask=littleEndianToNetworkOrder(dhcp.netmask);
   long network=Integer.toUnsignedLong(local & mask);
   long broadcast=Integer.toUnsignedLong((local & mask) | ~mask);
   long hostCount=broadcast-network-1;
   if(hostCount<1||hostCount>512)return;
   scanPool=Executors.newFixedThreadPool(32);
   CompletionService<ProbeResult> completion=new ExecutorCompletionService<>(scanPool);
   int submitted=0;
   for(long candidate=network+1;candidate<broadcast;candidate++){
    int address=(int)candidate;
    if(address==local)continue;
    final String ip=formatIpv4(address);
    completion.submit(()->probeDeviceInfo(ip)==null?null:new ProbeResult(ip));
    submitted++;
   }
   long deadline=System.currentTimeMillis()+7000;
   for(int completed=0;completed<submitted;completed++){
    long remaining=deadline-System.currentTimeMillis();
    if(remaining<=0)break;
    Future<ProbeResult> future=completion.poll(Math.min(remaining,250),TimeUnit.MILLISECONDS);
    if(future==null)continue;
    try{
     ProbeResult found=future.get();
     if(found!=null)devices.put(found.ip,"http://"+found.ip+":8060/");
    }catch(Exception ignored){}
   }
  }catch(Exception ignored){}
  finally{if(scanPool!=null)scanPool.shutdownNow();}
 }

 private static String httpGet(String address)throws Exception{
  HttpURLConnection c=(HttpURLConnection)new URL(address).openConnection();c.setConnectTimeout(2500);c.setReadTimeout(2500);
  try(java.io.InputStream in=c.getInputStream();ByteArrayOutputStream out=new ByteArrayOutputStream()){byte[] b=new byte[4096];int n;while((n=in.read(b))>0)out.write(b,0,n);return out.toString("UTF-8");}finally{c.disconnect();}
 }
 private static String xmlTag(String xml,String tag){Matcher m=Pattern.compile("(?is)<"+tag+"[^>]*>(.*?)</"+tag+">").matcher(xml);return m.find()?m.group(1).replaceAll("<[^>]+>","").trim():"";}
}
`;
fs.writeFileSync(path.join(dir,"RokuDiscoveryPlugin.java"),java);
let manifest=fs.readFileSync(manifestPath,"utf8");
for (const permission of ["android.permission.INTERNET","android.permission.ACCESS_NETWORK_STATE","android.permission.ACCESS_WIFI_STATE","android.permission.CHANGE_WIFI_MULTICAST_STATE"]) {
 if (!manifest.includes(permission)) manifest=manifest.replace("<application", '    <uses-permission android:name="'+permission+'" />\n    <application');
}
fs.writeFileSync(manifestPath,manifest);
console.log("Plugin nativo de descubrimiento SSDP/ECP de Roku integrado.");
