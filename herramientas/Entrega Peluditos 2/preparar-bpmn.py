"""Convierte Gestión de Leads en ejecutable y arma el BAR de ambos procesos."""
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
LEADS = ROOT / "bpmn" / "gestion-leads.bpmn"
OPPS = ROOT / "bpmn" / "oportunidades-fechas.bpmn"
BAR = ROOT / "despliegue-proceso-720.bar"
NS = {
    "bpmn": "http://www.omg.org/spec/BPMN/20100524/MODEL",
    "bpmndi": "http://www.omg.org/spec/BPMN/20100524/DI",
    "dc": "http://www.omg.org/spec/DD/20100524/DC",
    "di": "http://www.omg.org/spec/DD/20100524/DI",
    "flowable": "http://flowable.org/bpmn",
    "xsi": "http://www.w3.org/2001/XMLSchema-instance",
}
for prefix, uri in NS.items():
    ET.register_namespace(prefix, uri)
B = "{" + NS["bpmn"] + "}"
DI = "{" + NS["bpmndi"] + "}"
DDI = "{" + NS["di"] + "}"

tree = ET.parse(LEADS)
root = tree.getroot()
process = root.find("bpmn:process", NS)
process.set("isExecutable", "true")
process.find("bpmn:documentation", NS).text = (
    "El formulario inicia el proceso. Las tareas automáticas usan External Workers; "
    "la dueña resuelve la tarea humana en el panel. El correo del cupón se simula."
)
start = process.find("bpmn:startEvent", NS)
start.set("name", "Formulario recibido")
start.find("bpmn:outgoing", NS).text = "l3"
for element in list(process):
    if element.get("id") in ("welcome", "form", "l1", "l2"):
        process.remove(element)
flow = next(e for e in process if e.get("id") == "l3")
flow.set("sourceRef", "start")
follow = next(e for e in process if e.get("id") == "follow")
follow.attrib.pop("{" + NS["flowable"] + "}candidateGroups", None)
follow.set("{" + NS["flowable"] + "}assignee", "admin")
next(e for e in process if e.get("id") == "save").set("name", "Registrar lead pendiente")
next(e for e in process if e.get("id") == "coupon").set("name", "Generar y enviar cupón")
condition = next(e for e in process if e.get("id") == "l9").find("bpmn:conditionExpression", NS)
condition.text = '${resultado == "NO_CONCRETADA"}'
plane = root.find(".//bpmndi:BPMNPlane", NS)
for shape in list(plane):
    if shape.get("bpmnElement") in ("welcome", "form", "l1", "l2"):
        plane.remove(shape)
edge = next(e for e in plane if e.get("bpmnElement") == "l3")
for point in list(edge):
    edge.remove(point)
ET.SubElement(edge, DDI + "waypoint", {"x": "96", "y": "208"})
ET.SubElement(edge, DDI + "waypoint", {"x": "420", "y": "208"})
tree.write(LEADS, encoding="utf-8", xml_declaration=True)
with ZipFile(BAR, "w", ZIP_DEFLATED) as archive:
    archive.write(LEADS, LEADS.name)
    archive.write(OPPS, OPPS.name)
print("Procesos ejecutables incluidos:", LEADS.name, OPPS.name)
