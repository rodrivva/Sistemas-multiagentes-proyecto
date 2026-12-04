// La futura ontología proporcionará requisitos_cosecha(Cultivo, [recurso(Tipo, Cantidad), ...]).
// El namespace de la parcela en el .jcm identifica el artefacto durante toda la solicitud.
secuencia_cosecha(0).

@parcela_lista[atomic]
+Parcela::cosechable(true)
    : Parcela::cultivo(Cultivo) & requisitos_cosecha(Cultivo, _)
    <- ?secuencia_cosecha(N);
       Siguiente = N + 1;
       -+secuencia_cosecha(Siguiente);
       !solicitar_cosecha(cosecha(Siguiente), Parcela).

@solicitud_nueva[atomic]
+!solicitar_cosecha(Id, Parcela)
    : .ground(Id) & .atom(Parcela) & Parcela::cosechable(true) & Parcela::cultivo(Cultivo)
      & requisitos_cosecha(Cultivo, Requisitos)
      & not solicitud_pendiente(_, Parcela, _, _)
      & not solicitud_pendiente(Id, _, _, _) & not resultado_cosecha(Id, _)
    <- +solicitud_pendiente(Id, Parcela, Cultivo, Requisitos);
       .send(ag_recursos, request, solicitud_cosecha(Id, Parcela, Cultivo, Requisitos)).

@aceptacion_cosecha[atomic]
+!kqml_received(ag_recursos, agree, reserva_cosecha(Id), _)
    : solicitud_pendiente(Id, _, _, _)
    <- +solicitud_aceptada(Id).

@confirmacion_cosecha[atomic]
+!kqml_received(ag_recursos, inform, reserva_cosecha(Id, ok, Asignados), _)
    : solicitud_aceptada(Id) & solicitud_pendiente(Id, Parcela, Cultivo, Asignados)
    <- -solicitud_pendiente(Id, Parcela, Cultivo, Asignados);
       -solicitud_aceptada(Id);
       +asignacion_cosecha(Id, Parcela, Asignados);
       !cosechar_parcela(Id, Parcela, Cultivo).

+!cosechar_parcela(Id, Parcela, Cultivo)
    <- Parcela::cosechar(Cultivo);
       +resultado_cosecha(Id, cosechada).

-!cosechar_parcela(Id, Parcela, _)[error_msg(Motivo)]
    <- +resultado_cosecha(Id, fallo_parcela(Parcela, Motivo)).

@cierre_cosecha[atomic]
+!kqml_received(ag_recursos, Respuesta, reserva_cosecha(Id, Motivo), _)
    : solicitud_pendiente(Id, Parcela, Cultivo, Requisitos)
      & ((Respuesta == failure & solicitud_aceptada(Id))
         | (not solicitud_aceptada(Id) & (Respuesta == refuse | Respuesta == not_understood)))
    <- -solicitud_pendiente(Id, Parcela, Cultivo, Requisitos);
       -solicitud_aceptada(Id);
       +resultado_cosecha(Id, terminado(Respuesta, Motivo)).

// Una confirmación duplicada, incompleta o de otra solicitud no habilita la cosecha.
+!kqml_received(ag_recursos, inform, reserva_cosecha(_, ok, _), _).
