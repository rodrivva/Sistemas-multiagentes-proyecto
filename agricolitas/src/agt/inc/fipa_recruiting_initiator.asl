// Modulo reutilizable: Rol Initiator del protocolo FIPA Recruiting
// Incluir en cualquier agente que necesite notificar incidencias a ag_incidencias.
//
// Uso:
//   !notificar_incidencia(Id, Tipo, Detalles)
//
// Eventos de creencia generados para el agente:
//   +incidencia_asignada(Id, AgenteReclutado)
//   +incidencia_resuelta(Id, Tipo, Resultado, Resolutor)
//   +incidencia_fallida(Id, Motivo)

+!notificar_incidencia(Id, Tipo, Detalles) : play(Coord, coord_incidencias, _) //busco en el workspace de la organizacion el agente coordinador de incidencias
    <- .my_name(Yo);
       .print("Enviando proxy de incidencia ", Id, " (", Tipo, ") a ", Coord, ".");
       .send(Coord, proxy, proxy(incidencia(Tipo), resolver(Id, Tipo, Detalles, Yo), max_agentes(1))).

+!notificar_incidencia(Id, Tipo, Detalles) //Hardcodeado en un principio para mandarlo todo a ag_incidencias. Sin uso actual
    <- .my_name(Yo);
       .print("[FIPA-Recruiting/Initiator] Enviando proxy de incidencia ", Id, " (", Tipo, ") a ag_incidencias.");
       .send(ag_incidencias, proxy, proxy(incidencia(Tipo), resolver(Id, Tipo, Detalles, Yo), max_agentes(1))).

// Respuesta AGREE del Recruiter (acepta buscar un agente capaz)
+!kqml_received(Recruiter, agree, proxy_aceptado(Id), _MsgId)
    <- .print("[FIPA-Recruiting/Initiator] ", Recruiter, " acepto el proxy para incidencia ", Id, ".").

// Respuesta REFUSE del Recruiter (solicitud rechazada)
+!kqml_received(Recruiter, refuse, motivo(Id, Motivo), _MsgId)
    <- .print("[FIPA-Recruiting/Initiator] ", Recruiter, " rechazo el proxy de ", Id, ": ", Motivo);
       +incidencia_fallida(Id, refuse(Motivo)).

// Respuesta INFORM (proxy-done) del Recruiter: ya hay un agente reclutado
+!kqml_received(Recruiter, inform, proxy_done(Id, AgenteReclutado), _MsgId)
    <- .print("[FIPA-Recruiting/Initiator] ", Recruiter, " recluto a ", AgenteReclutado, " para incidencia ", Id, ".");
       +incidencia_asignada(Id, AgenteReclutado).

// Respuesta directa INFORM del agente reclutado (esencia de FIPA Recruiting)
+!kqml_received(Resolutor, inform, incidencia_resuelta(Id, Tipo, Resultado), _MsgId)
    <- .print("[FIPA-Recruiting/Initiator] ", Resolutor, " resolvio directamente ", Id, " (", Tipo, "): ", Resultado);
       +incidencia_resuelta(Id, Tipo, Resultado, Resolutor).

// Fallo: el Recruiter no encontro agentes capaces en el DF (failure-no-match)
+!kqml_received(Recruiter, failure, no_match(Id, Tipo), _MsgId)
    <- .print("[FIPA-Recruiting/Initiator] ", Recruiter, " no encontro agentes capaces para ", Id, " (", Tipo, ").");
       +incidencia_fallida(Id, no_match(Tipo)).

// Fallo: todos los candidatos rechazaron el reclutamiento (failure-proxy)
+!kqml_received(Recruiter, failure, proxy_failed(Id, Tipo), _MsgId)
    <- .print("[FIPA-Recruiting/Initiator] ", Recruiter, " no pudo reclutar ningun agente para ", Id, " (", Tipo, ").");
       +incidencia_fallida(Id, proxy_failed(Tipo)).

// Fallo directo del agente reclutado durante la ejecucion
+!kqml_received(Resolutor, failure, incidencia_fallida(Id, Tipo, Motivo), _MsgId)
    <- .print("[FIPA-Recruiting/Initiator] ", Resolutor, " fallo al resolver ", Id, " (", Tipo, "): ", Motivo);
       +incidencia_fallida(Id, fallo_resolucion(Resolutor, Motivo)).


  

  