// Hecho por Chema: protocolo de reserva para preparación y siembra.
// Reutiliza lote_valido y unidades_cosecha para el inventario de artefactos.
// Se conserva cada petición para contestar reenvíos sin repetir adquisiciones.
@recibir_siembra[atomic] //recibe solicitud de siembra y la procesa
+!kqml_received(ag_cultivo,request,solicitud_siembra(Id,P,C,L),Msg)
    <- if (not .ground(Id)) {
           .send(ag_cultivo,not_understood,reserva_siembra(Msg,identificador_invalido))
       } elif (reserva_siembra_peticion(Id,P,C,L)) {
           !repetir_siembra(Id)
       } elif (reserva_siembra_peticion(Id,_,_,_)) {
           .send(ag_cultivo,not_understood,reserva_siembra(Id,identificador_reutilizado))
       } elif (not .atom(P) | not .string(C) | not .ground(L) | not .list(L)
               | not lote_valido(L) | not P::area(_) | not perfil_cultivo(C,_,_,_)) {
           .send(ag_cultivo,not_understood,reserva_siembra(Id,peticion_invalida))
       } else {
           ?P::area(Area);
           if (not lote_siembra(P,C,Area,L) | not factores_lote_validos(L)) {
               .send(ag_cultivo,not_understood,reserva_siembra(Id,requisitos_incorrectos))
           } else {
               +reserva_siembra_peticion(Id,P,C,L);
               if (.member(recurso(T,N),L) & unidades_cosecha(T,D) & D < N) {
                   +reserva_siembra_respuesta(Id,refuse,reserva_siembra(Id,insuficiente(T,N,D)));
                   !repetir_siembra(Id)
               } else {
                   +reserva_siembra_estado(Id,reservando);
                   .send(ag_cultivo,agree,reserva_siembra(Id));
                   !!reservar_siembra(Id,L)
               }
           }
       }.

// Hecho por Chema: el reenvío de agree antes de ok permite recuperar ambas
// respuestas incluso cuando se perdió la primera aceptación.
+!repetir_siembra(Id) //comunica el estado de una solicitud de siembra previa
    <- if (reserva_siembra_estado(Id,reservando)) {
           .send(ag_cultivo,agree,reserva_siembra(Id))
       } elif (reserva_siembra_respuesta(Id,Acto,Contenido)) {
           if (Acto == inform) { .send(ag_cultivo,agree,reserva_siembra(Id)) }
           .send(ag_cultivo,Acto,Contenido);
           if (Acto == refuse | Acto == failure) {
               .send(ag_cultivo,inform,espera_siembra(Id,5000))
           }
       }.

// Hecho por Chema: cada adquisición confirmada queda anotada por solicitud.
// La exclusión de la intención evita intercalar otra reserva en este gestor.
@reservar_siembra[atomic]
+!reservar_siembra(Id,L) //reserva lo necesario para la siembra
    <- for (.member(recurso(T,N),L)) {
           if (T::cantidad(_)) { T::consumir(N) }
        //    else { T::reservar(N) }
            else { !reservar_por_tipo(siembra(Id), T, N) }
           +reserva_siembra_unidades(Id,T,N)
       }
       -reserva_siembra_estado(Id,_); +reserva_siembra_estado(Id,asignada);
       +reserva_siembra_respuesta(Id,inform,reserva_siembra(Id,ok,L));
       !repetir_siembra(Id).

// Hecho por Chema: antes de comunicar un fallo se deshacen las adquisiciones.
-!reservar_siembra(Id,_)[error_msg(Motivo)]
    <- -reserva_siembra_estado(Id,_); +reserva_siembra_estado(Id,devolviendo);
       +reserva_siembra_fallo(Id,Motivo);
       !!devolver_siembra(Id,fallo_reserva).

// Hecho por Chema: sólo el primer resultado inicia el cierre.
// La maquinaria se libera siempre; las semillas se reponen si la siembra falló.
@resultado_recibido_siembra[atomic] //recibe el resultado de la siembra
+!kqml_received(ag_cultivo,Acto,resultado_siembra(Id,Resultado),_)
    : reserva_siembra_estado(Id,asignada)
      & ((Acto == inform & Resultado == sembrada) | Acto == failure)
    <- if (Acto == inform) { Estado = sembrada } else { Estado = fallo_siembra }
       -reserva_siembra_estado(Id,_); +reserva_siembra_estado(Id,devolviendo);
       !!devolver_siembra(Id,Estado).

// Hecho por Chema: el cierre guardado permite recuperar una confirmación perdida.
+!kqml_received(ag_cultivo,_,resultado_siembra(Id,_),_)
    : reserva_siembra_cierre(Id,Estado)
    <- .send(ag_cultivo,inform,cierre_siembra(Id,Estado)).
+!kqml_received(ag_cultivo,_,resultado_siembra(_,_),_).

@devolver_siembra[atomic]
+!devolver_siembra(Id,Estado) //devuelve la maquinaria utilizada y contabiliza el kilometraje
    <- if (Estado == sembrada) {
           ?reserva_siembra_peticion(Id,P,_,L);
           ?P::area(Area);
           !devolver_maquinas(siembra(Id), L, Area)
       } else { !devolver_maquinas(siembra(Id), [], 0) }
       for (reserva_siembra_unidades(Id,T,N)) {
           if (Estado \== sembrada & T::cantidad(_)) { T::reponer(N) }
           -reserva_siembra_unidades(Id,T,N)
       }
       -reserva_siembra_estado(Id,_); +reserva_siembra_estado(Id,cerrada);
       if (Estado == fallo_reserva) {
           ?reserva_siembra_fallo(Id,Motivo);
           +reserva_siembra_respuesta(Id,failure,reserva_siembra(Id,fallo_reserva(Motivo)));
           !repetir_siembra(Id)
       } else {
           +reserva_siembra_cierre(Id,Estado);
           .send(ag_cultivo,inform,cierre_siembra(Id,Estado))
       }.

// Hecho por Chema: una devolución fallida conserva sus apuntes y se reintenta
// hasta completar el cierre, sin liberar dos veces los recursos ya devueltos.
-!devolver_siembra(Id,Estado)[error_msg(Motivo)] //reintenta la devolucion
    <- .print("[Siembra] Devolución pendiente ",Id,": ",Motivo);
       .wait(5000);
       !!devolver_siembra(Id,Estado).
