// Proyecto de Apps Script dedicado a envíos. Implementar como la cuenta de Peluditos.
function prepararCorreo() {
  const props = PropertiesService.getScriptProperties();
  if (!props.getProperty('SEND_KEY')) {
    props.setProperty('SEND_KEY', Utilities.getUuid() + Utilities.getUuid());
  }
  const banner = contenidoCorreoPeluditos('Vista previa del mensaje.').inlineImages.bannerPeluditos;
  console.log('Banner PNG listo: ' + banner.getBytes().length + ' bytes.');
  console.log('Destinatarios disponibles hoy: ' + MailApp.getRemainingDailyQuota());
}

function doPost(e) {
  const responder = estado => ContentService.createTextOutput(JSON.stringify({estado}))
    .setMimeType(ContentService.MimeType.JSON);
  let datos;
  try { datos = JSON.parse(e.postData.contents); } catch (_) { return responder('invalido'); }
  const props = PropertiesService.getScriptProperties();
  const clave = props.getProperty('SEND_KEY');
  if (!clave || clave !== datos?.clave) return responder('denegado');
  const {id, destinatario, asunto, mensaje} = datos;
  if (typeof id !== 'string' || !/^[a-zA-Z0-9_:-]{1,160}$/.test(id) ||
      typeof destinatario !== 'string' || !/^[^\s@,;<>]+@[^\s@,;<>]+\.[^\s@,;<>]+$/.test(destinatario) ||
      typeof asunto !== 'string' || !asunto.trim() || asunto.length > 250 || /[\r\n]/.test(asunto) ||
      typeof mensaje !== 'string' || !mensaje.trim() || mensaje.length > 20000) return responder('invalido');
  const lock = LockService.getScriptLock();
  if (!lock.tryLock(8000)) return responder('ocupado');
  try {
    const registro = 'envio:' + id;
    const huella = Utilities.base64EncodeWebSafe(Utilities.computeDigest(
      Utilities.DigestAlgorithm.SHA_256, JSON.stringify([destinatario, asunto, mensaje]), Utilities.Charset.UTF_8));
    const anterior = props.getProperty(registro);
    if (anterior === 'OK ' + huella) return responder('aceptado');
    if (anterior) return responder('revisar');
    if (MailApp.getRemainingDailyQuota() < 1) return responder('sin_cuota');
    const contenido = contenidoCorreoPeluditos(mensaje);
    // La reserva previa evita reenviar si se pierde la confirmación del proveedor.
    props.setProperty(registro, 'PENDIENTE ' + huella);
    MailApp.sendEmail({to: destinatario, subject: asunto, name: 'Peluditos Pet Chile', ...contenido});
    props.setProperty(registro, 'OK ' + huella);
    return responder('aceptado');
  } catch (_) {
    return responder('revisar');
  } finally {
    lock.releaseLock();
  }
}
