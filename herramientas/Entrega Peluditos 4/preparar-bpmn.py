"""Empaqueta los dos BPMN ejecutables para desplegarlos en Flowable."""
import argparse
from hashlib import sha256
import os
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

def empaquetar():
    proyecto = Path(__file__).resolve().parents[1]
    modelos = proyecto / "BPMN"
    destino = proyecto / ".runtime" / "despliegue-proceso-720.bar"
    destino.parent.mkdir(exist_ok=True)
    with ZipFile(destino, "w", compression=ZIP_DEFLATED) as paquete:
        for nombre in ("gestion-leads.bpmn", "oportunidades-fechas.bpmn"):
            paquete.write(modelos / nombre, arcname=nombre)
    return destino


def desplegar(archivo, solo_si_cambia=False):
    import requests

    base = os.getenv("FLOWABLE_BASE", "http://127.0.0.1:8080/flowable-rest").rstrip("/")
    auth = (os.getenv("FLOWABLE_USER", "rest-admin"), os.getenv("FLOWABLE_PASSWORD", "test"))
    estado = archivo.with_suffix(".sha256")
    with ZipFile(archivo) as paquete:
        firma = sha256(b"".join(paquete.read(nombre) for nombre in sorted(paquete.namelist()))).hexdigest()
    try:
        if solo_si_cambia and estado.exists() and estado.read_text(encoding="ascii").strip() == firma:
            definiciones = requests.get(base + "/service/repository/process-definitions", auth=auth,
                                       params={"latest": "true", "size": 100}, timeout=30)
            definiciones.raise_for_status()
            claves = {definicion["key"] for definicion in definiciones.json()["data"]}
            if {"gestionLeads", "oportunidadesFechas"} <= claves:
                print("Los dos BPMN ya estan publicados.")
                return
        with archivo.open("rb") as paquete:
            respuesta = requests.post(base + "/service/repository/deployments", auth=auth,
                                       files={"file": (archivo.name, paquete)}, timeout=90)
            respuesta.raise_for_status()
    except requests.RequestException as error:
        raise SystemExit(f"No se pudieron desplegar los BPMN en {base}. Revisa Flowable y las credenciales.") from error
    estado.write_text(firma, encoding="ascii")
    print("Procesos desplegados en Flowable 7.2.")


if __name__ == "__main__":
    argumentos = argparse.ArgumentParser()
    modo = argumentos.add_mutually_exclusive_group()
    modo.add_argument("--desplegar", action="store_true")
    modo.add_argument("--desplegar-si-cambio", action="store_true")
    opciones = argumentos.parse_args()
    archivo = empaquetar()
    if opciones.desplegar or opciones.desplegar_si_cambio:
        desplegar(archivo, opciones.desplegar_si_cambio)
