// Hecho por Chema: publicar la fila cuando ambos gestores confirman el alta.
// Cada namespace identifica una parcela. La primera percepción carga la fila completa.
+P::estado_cultivo(_) <- !evaluar_riego(P); !refrescar_parcela(P).
+P::ultima_cosecha(_, _, _) <- !refrescar_parcela(P).
+P::regado(_) <- !refrescar_parcela(P).
+P::madurez(_) <- !refrescar_parcela(P).

@refrescar_monitor[atomic]
+!refrescar_parcela(P)
    : parcela_habilitada(P) & P::id(Id) & P::cultivo(Actual) & P::madurez(M) & P::estado_cultivo(Base)
      & P::ultima_cosecha(Ultimo, Cantidad, Unidad)
    <- .term2string(P, Clave);
       if (labor_en_curso(_,P,Tipo,C,_,_,_,_)) {
           if (Tipo == siembra) { E = "Sembrando" } else { E = "Recolectando" }
       } elif (espera_maquinaria(P)) { E = "Esperando recursos"; C = Actual }
       else { E = Base; C = Actual }
       if (Unidad == "") { Produccion = "Sin dato" }
       else { .concat(Ultimo, " · ", Cantidad, " ", Unidad, Produccion) }
       if (not parcela_en_monitor(P)) {
           monitor::registrarParcela(Clave, Id, C, M, E, Produccion);
           +parcela_en_monitor(P)
       } else {
           monitor::actualizarEstado(Clave, C, E, Produccion);
           monitor::actualizarMadurez(Clave, M)
       }
       ?P::regado(R); monitor::actualizarRiego(Clave,R).
+!refrescar_parcela(_).

// Hecho por Chema: registrar la solicitud explícitamente antes de recibir respuestas.
// La traza observa las decisiones del iniciador. Las operaciones de pantalla se
// ejecutan en intenciones separadas de la reserva y de la cosecha.
@mostrar_peticion[atomic]
+!mostrar_solicitud_cosecha(Id, Parcela, Cultivo, Requisitos)
    <- .term2string(Id, Clave);
       .term2string(Parcela, ClaveParcela);
       .term2string(Requisitos, Pedidos);
       monitor::registrarSolicitud(Clave, ClaveParcela, Cultivo, Pedidos);
       monitor::registrarEvento(Clave, "request → ag_recursos: solicitud de recolección").

@mostrar_aceptacion[atomic]
+solicitud_aceptada(Id)
    <- .term2string(Id, Clave);
       monitor::actualizarSolicitud(Clave, "Aceptada", "—");
       monitor::registrarEvento(Clave, "agree ← ag_recursos: solicitud aceptada").

@mostrar_asignacion[atomic]
+asignacion_cosecha(Id, _, Asignados)
    <- .term2string(Id, Clave);
       .term2string(Asignados, Recursos);
       monitor::registrarRecursos(Clave, Recursos);
       .concat("inform ← ag_recursos: reserva confirmada ", Recursos, Mensaje);
       monitor::registrarEvento(Clave, Mensaje).

+resultado_cosecha(Id, cosechada)
    <- .term2string(Id, Clave);
       monitor::registrarEvento(Clave, "Cosecha completada").

@mostrar_fallo_cosecha[atomic]
+resultado_cosecha(Id, fallo_parcela(_, Motivo))
    <- .term2string(Id, Clave);
       monitor::actualizarSolicitud(Clave, "Fallo de cosecha", Motivo);
       monitor::registrarEvento(Clave, Motivo).

@mostrar_cierre[atomic]
+resultado_cosecha(Id, terminado(Respuesta, Motivo))
    <- if (Respuesta == refuse) { Estado = "Rechazada" }
       elif (Respuesta == failure) { Estado = "Fallo de reserva" }
       else { Estado = "Petición no entendida" }
       .term2string(Id, Clave);
       .term2string(Motivo, Detalle);
       monitor::actualizarSolicitud(Clave, Estado, Detalle);
       .concat(Respuesta, " ← ag_recursos: ", Detalle, Mensaje);
       monitor::registrarEvento(Clave, Mensaje).

// Hecho por Chema: mostrar las esperas y el cierre de la reserva de recolección.
+cosecha_estado(Id,esperando)
    <- ?cosecha_peticion(Id,P,_,_); !refrescar_parcela(P); .term2string(Id,Clave);
       monitor::actualizarSolicitud(Clave,"Esperando recursos","Reintento en cinco segundos").
+cosecha_estado(Id,cerrando)
    <- .term2string(Id,Clave);
       monitor::actualizarSolicitud(Clave,"Devolución pendiente","Esperando cierre de Recursos").
+cosecha_estado(Id,devolviendo)
    <- .term2string(Id,Clave);
       monitor::actualizarSolicitud(Clave,"Devolución pendiente","Compensando reserva fallida").

espera_maquinaria(P) :- siembra_activa(P,I) & siembra_estado(I,F) & .member(F,[solicitada,aceptada,esperando]).
espera_maquinaria(P) :- cosecha_activa(P,I) & cosecha_estado(I,F) & .member(F,[solicitada,aceptada,esperando]).
+labor_en_curso(_,P,_,_,_,_,_,_) <- !refrescar_parcela(P).
-labor_en_curso(_,P,_,_,_,_,_,_) <- !refrescar_parcela(P).
+siembra_estado(I,_) : siembra_peticion(I,P,_,_) <- !refrescar_parcela(P).
+cosecha_estado(I,solicitada) : cosecha_peticion(I,P,_,_) <- !refrescar_parcela(P).
