"""Rebuild the Studio place from the four editable source files."""
from pathlib import Path
import xml.etree.ElementTree as ET
root=Path(__file__).resolve().parent
place=ET.Element("roblox",version="4")
def item(parent,cls,name,source=None):
    child=ET.SubElement(parent,"Item",{"class":cls,"referent":"RBX"+name})
    props=ET.SubElement(child,"Properties")
    ET.SubElement(props,"string",name="Name").text=name
    if source:
        ET.SubElement(props,"ProtectedString",name="Source").text=(root/"src"/source).read_text(encoding="utf-8")
    return child
rs=item(place,"ReplicatedStorage","ReplicatedStorage")
item(rs,"ModuleScript","Catalogo","Catalogo.lua")
item(rs,"ModuleScript","Taller","Taller.lua")
item(rs,"ModuleScript","Locales","Locales.lua")
item(rs,"RemoteFunction","Mostrador")
item(item(place,"ServerScriptService","ServerScriptService"),"Script","Servidor","Servidor.lua")
sp=item(place,"StarterPlayer","StarterPlayer")
item(item(sp,"StarterPlayerScripts","StarterPlayerScripts"),"LocalScript","Juego","Juego.client.lua")
ET.ElementTree(place).write(root/"LostPair.rbxlx",encoding="utf-8",xml_declaration=True)
