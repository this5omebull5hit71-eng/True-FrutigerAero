# App de mentira para probar la bandeja (TrayCluster.qml). Escribe lo que recibe; "Salir del todo" la cierra.
#   python3 pruebas-bandeja.py <id> <título> <icono> [Active|Passive|NeedsAttention]
import sys,os
from gi.repository import Gio,GLib
ID,TIT,ICO=sys.argv[1:4]; EST=sys.argv[4] if len(sys.argv)>4 else "Active"
X='''<node><interface name="org.kde.StatusNotifierItem"><property name="Category" type="s" access="read"/><property name="Id" type="s" access="read"/><property name="Title" type="s" access="read"/><property name="Status" type="s" access="read"/><property name="IconName" type="s" access="read"/><property name="ItemIsMenu" type="b" access="read"/><property name="Menu" type="o" access="read"/><method name="Activate"><arg type="i" direction="in"/><arg type="i" direction="in"/></method><method name="SecondaryActivate"><arg type="i" direction="in"/><arg type="i" direction="in"/></method><method name="ContextMenu"><arg type="i" direction="in"/><arg type="i" direction="in"/></method><method name="Scroll"><arg type="i" direction="in"/><arg type="s" direction="in"/></method></interface>
<interface name="com.canonical.dbusmenu"><property name="Version" type="u" access="read"/><property name="Status" type="s" access="read"/><method name="GetLayout"><arg type="i" direction="in"/><arg type="i" direction="in"/><arg type="as" direction="in"/><arg type="u" direction="out"/><arg type="(ia{sv}av)" direction="out"/></method><method name="AboutToShow"><arg type="i" direction="in"/><arg type="b" direction="out"/></method><method name="Event"><arg type="i" direction="in"/><arg type="s" direction="in"/><arg type="v" direction="in"/><arg type="u" direction="in"/></method><method name="GetGroupProperties"><arg type="ai" direction="in"/><arg type="as" direction="in"/><arg type="a(ia{sv})" direction="out"/></method></interface></node>'''
V=GLib.Variant
def it(i,h=(),**p): return (i,{k.replace("_","-"):V({str:"s",bool:"b",int:"i"}[type(v)],v) for k,v in p.items()},list(h))
T=it(0,[it(1,label="Abrir _biblioteca"),it(2,label="Amigos",toggle_type="checkmark",toggle_state=1),it(3,type="separator"),it(4,[it(41,label="Disponible"),it(42,label="Ausente")],label="Estado",children_display="submenu"),it(5,label="Buscar actualizaciones",enabled=False),it(9,label="Salir del todo")],children_display="submenu")
P={"Category":V("s","ApplicationStatus"),"Id":V("s",ID),"Title":V("s",TIT),"Status":V("s",EST),"IconName":V("s",ICO),"ItemIsMenu":V("b",False),"Menu":V("o","/Menu"),"Version":V("u",3)}
def find(n,i):
    if n[0]==i: return n
    for c in n[2]:
        x=find(c,i)
        if x: return x
def v(n): return V("(ia{sv}av)",(n[0],n[1],[v(c) for c in n[2]]))
def call(c,s,p,i,m,a,inv):
    a=a.unpack()
    if m=="GetLayout": inv.return_value(V.new_tuple(V("u",1),v(find(T,a[0])))); return
    if m=="AboutToShow": inv.return_value(V("(b)",(False,))); return
    if m=="GetGroupProperties": inv.return_value(V("(a(ia{sv}))",([],))); return
    inv.return_value(None)
    if m!="Event" or a[1]=="clicked": print(ID,m,a[0] if m=="Event" else "",flush=True)
    if m=="Event" and a[:2]==(9,"clicked"): GLib.timeout_add(80,lambda:os._exit(0))
b=Gio.bus_get_sync(Gio.BusType.SESSION); n=Gio.DBusNodeInfo.new_for_xml(X)
get=lambda c,s,p,i,k:(V("s","normal") if i.endswith("menu") and k=="Status" else P[k])
b.register_object("/StatusNotifierItem",n.interfaces[0],call,get,None); b.register_object("/Menu",n.interfaces[1],call,get,None)
reg=lambda *a:b.call("org.kde.StatusNotifierWatcher","/StatusNotifierWatcher","org.kde.StatusNotifierWatcher","RegisterStatusNotifierItem",V("(s)",(b.get_unique_name(),)),None,0,-1,None,None)
Gio.bus_watch_name_on_connection(b,"org.kde.StatusNotifierWatcher",0,reg,None); GLib.MainLoop().run()
