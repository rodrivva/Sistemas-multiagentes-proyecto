// Modulo reutilizable: Rol Participant (agente reclutable) del protocolo FIPA Recruiting
// Incluir en agentes que dispongan de medios para resolver incidencias.
//
// Requisitos en el agente que lo incluye:
//   1. Registrar capacidades en el DF al arrancar: .df_register("incidencia(tipo)")
//   2. Definir reglas/creencias: puede_resolver(Tipo, Detalles)
//   3. Implementar planes: +!ejecutar_resolucion(Id, Tipo, Detalles, Solicitante)
//      que llamen a !finalizar_incidencia(Id, Tipo, Solicitante, Resultado)
//      o !fallar_incidencia(Id, Tipo, Solicitante, Motivo).

// Recepcion de REQUEST desde el Recruiter: el agente dispone de medios -> AGREE
+!kqml_received(Recruiter, request, resolver(Id, Tipo, Detalles, Solicitante), _MsgId)
    : puede_resolver(Tipo, Detalles)
    <- .print("[FIPA-Recruiting/Participant] Acepto resolver incidencia ", Id, " (", Tipo, ") solicitada por ", Solicitante, ".");
       +reclutador_de(Id, Recruiter);
       .send(Recruiter, agree, incidencia_aceptada(Id));
       !!ejecutar_resolucion(Id, Tipo, Detalles, Solicitante).

// Recepcion de REQUEST desde el Recruiter: el agente NO dispone de medios -> REFUSE
+!kqml_received(Recruiter, request, resolver(Id, Tipo, Detalles, _Solicitante), _MsgId)
    : not puede_resolver(Tipo, Detalles)
    <- .print("[FIPA-Recruiting/Participant] Rechazo incidencia ", Id, " (", Tipo, "): sin medios o no disponible.");
       .send(Recruiter, refuse, incidencia_rechazada(Id, sin_medios)).

// Cierre exitoso: responde directamente al Solicitante (FIPA Recruiting) y notifica cierre al Recruiter
+!finalizar_incidencia(Id, Tipo, Solicitante, Resultado)
    : reclutador_de(Id, Recruiter)
    <- -reclutador_de(Id, Recruiter);
       .print("[FIPA-Recruiting/Participant] Incidencia ", Id, " resuelta. Informando directamente a ", Solicitante, ".");
       .send(Solicitante, inform, incidencia_resuelta(Id, Tipo, Resultado));
       .send(Recruiter, inform, incidencia_cerrada(Id, Resultado)).

+!finalizar_incidencia(Id, Tipo, Solicitante, Resultado)
    <- .send(Solicitante, inform, incidencia_resuelta(Id, Tipo, Resultado));
       .send(ag_incidencias, inform, incidencia_cerrada(Id, Resultado)).

// Cierre con fallo tras haber aceptado la incidencia
+!fallar_incidencia(Id, Tipo, Solicitante, Motivo)
    : reclutador_de(Id, Recruiter)
    <- -reclutador_de(Id, Recruiter);
       .print("[FIPA-Recruiting/Participant] Fallo al resolver ", Id, ": ", Motivo);
       .send(Solicitante, failure, incidencia_fallida(Id, Tipo, Motivo));
       .send(Recruiter, failure, incidencia_fallida_ejecucion(Id, Motivo)).

+!fallar_incidencia(Id, Tipo, Solicitante, Motivo)
    <- .send(Solicitante, failure, incidencia_fallida(Id, Tipo, Motivo));
       .send(ag_incidencias, failure, incidencia_fallida_ejecucion(Id, Motivo)).
