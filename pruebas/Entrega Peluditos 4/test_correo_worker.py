import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import Mock, patch
import requests

BASE = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(BASE / "panel-peluditos"), str(BASE / "worker-python")]
import negocio
import worker

class CorreoTest(unittest.TestCase):
    def setUp(self):
        carpeta = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.enterContext(patch.multiple(negocio, DB=carpeta / "negocio.sqlite3", DATA=carpeta))
        negocio.initialize()
        self.job = SimpleNamespace(process_instance_id="instancia1")

    def panel(self, path, data):
        if path.endswith("preparar"):
            return negocio.preparar_envio(data)
        if path.endswith("confirmar"):
            negocio.confirmar_envio(data["id"])
        return {}

    def test_reintento_conserva_cupon_y_confirma_una_vez(self):
        respuesta = Mock()
        respuesta.json.return_value = {"estado": "aceptado", "id":"instancia1:cupon"}
        with patch.object(worker, "panel", self.panel), patch.object(worker.requests, "post",
                 side_effect=[requests.Timeout(), respuesta]) as post:
            with self.assertRaises(requests.Timeout):
                worker.enviar(self.job,"cupon","demo@example.com","Cupón","Código A","A")
            self.assertEqual(negocio.read_state()["correosPendientes"],1)
            for _ in range(2):
                self.assertEqual(worker.enviar(self.job,"cupon","demo@example.com","Cupón","Código B","B"),"A")
            self.assertEqual(post.call_count,2)
            self.assertEqual(post.call_args.kwargs["data"]["mensaje"],"Código A")
            self.assertEqual(negocio.read_state()["correosPendientes"],0)

    def test_campana_respeta_texto_y_exige_confirmacion(self):
        self.job.variables = [SimpleNamespace(name=k,value=v) for k,v in
          {"destinatario":"demo@example.com","mensajeFinal":"Texto editado","asunto":"Cumple de Luna"}.items()]
        respuesta = Mock()
        respuesta.json.return_value = {"simulado":True}
        with patch.object(worker,"panel",self.panel), patch.object(worker.requests,"post",return_value=respuesta) as post:
            with self.assertRaises(requests.RequestException):
                worker.procesar("enviarCorreo")(self.job,Mock())
            self.assertEqual(post.call_args.kwargs["data"]["asunto"],"Cumple de Luna")
            self.assertEqual(post.call_args.kwargs["data"]["mensaje"],"Texto editado")
            self.assertEqual(negocio.read_state()["correosPendientes"],1)

if __name__=="__main__":
    unittest.main()
