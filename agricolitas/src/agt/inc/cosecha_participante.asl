// Cada tipo de recurso identifica un lote físico mediante su namespace en el .jcm.
lote_valido([]).
lote_valido([recurso(Tipo, N)|Resto]) :-
    .atom(Tipo) & .number(N) & N > 0 & N <= 2147483647 & N == math.floor(N)
    & not .member(recurso(Tipo, _), Resto) & lote_valido(Resto).

// unidades_cosecha(Tipo, D) :- Tipo::status("operativa") & Tipo::disponibles(D).     //(HE CAMBIADO ESTO por lo que está abajo. En principio no debe romper nada)
// unidades_cosecha(Tipo, 0) :- Tipo::status("mantenimiento").                        //en principio...
// unidades_cosecha(Tipo, D) :- Tipo::cantidad(D).
// unidades_cosecha(Tipo, 0) :- not Tipo::disponibles(_) & not Tipo::cantidad(_).

unidad_disponible_ns(Ns, D) :- Ns::status("operativa") & Ns::disponibles(D).
unidad_disponible_ns(Ns, 0) :- not (Ns::status("operativa") & Ns::disponibles(_)).

unidades_cosecha(Tipo, D) :- Tipo::cantidad(D).
unidades_cosecha(Tipo, Total) :-
    not Tipo::cantidad(_)
    & instancias_tipo(Tipo, Lista)
    & .findall(D, .member(Ns, Lista) & unidad_disponible_ns(Ns, D), Ds)
    & sumar_lista(Ds, Total).




// Hecho por Chema: protocolo de reserva para recolección.
// Reutiliza lote_valido y unidades_cosecha para el inventario de artefactos.
// Se conserva cada petición para contestar reenvíos sin repetir adquisiciones.
@recibir_cosecha[atomic] //recibe solicitud de cosecha y la procesa
+!kqml_received(ag_cultivo,request,solicitud_cosecha(Id,P,C,L),Msg)
    <- if (not .ground(Id)) {
           .send(ag_cultivo,not_understood,reserva_cosecha(Msg,identificador_invalido))
       } elif (reserva_cosecha_peticion(Id,P,C,L)) { //peticion repetida
           !repetir_cosecha(Id)
       } elif (reserva_cosecha_peticion(Id,_,_,_)) {
           .send(ag_cultivo,not_understood,reserva_cosecha(Id,identificador_reutilizado))
       } elif (not .atom(P) | not .string(C) | not .ground(L) | not .list(L)
               | not lote_valido(L) | not P::area(_) | not perfil_cultivo(C,_,_,_) | not P::cultivo(C) | not P::cosechable(true)) {
           .send(ag_cultivo,not_understood,reserva_cosecha(Id,peticion_invalida))
       } elif (reserva_cosecha_peticion(Otro,P,_,_) 
                 & reserva_cosecha_estado(Otro,Estado) & Estado \== cerrada) {
           +reserva_cosecha_peticion(Id,P,C,L);
           +reserva_cosecha_respuesta(Id,refuse,reserva_cosecha(Id,parcela_ocupada(P)));
           !repetir_cosecha(Id)
       } else {
           ?P::area(Area);
           if (not lote_cosecha(C,Area,L) | not factores_lote_validos(L)) {
               .send(ag_cultivo,not_understood,reserva_cosecha(Id,requisitos_incorrectos))
           } else {
               +reserva_cosecha_peticion(Id,P,C,L);
                if (.member(recurso(T,N),L) & not T::cantidad(_)
                    & instancias_tipo(T, Lista) & not (.member(Ns, Lista) & Ns::status("operativa"))) {
            //    if (.member(recurso(T,N),L)
            //        & (not T::status("operativa") | not T::disponibles(_))) {
                   +reserva_cosecha_respuesta(Id,refuse,reserva_cosecha(Id,maquinaria_no_operativa));
                   !repetir_cosecha(Id)
               } elif (.member(recurso(T,N),L) & unidades_cosecha(T,D) & D < N) {
                   +reserva_cosecha_respuesta(Id,refuse,reserva_cosecha(Id,insuficiente(T,N,D)));
                   !repetir_cosecha(Id)
               } else {
                   +reserva_cosecha_estado(Id,reservando);
                   .send(ag_cultivo,agree,reserva_cosecha(Id));
                   !!reservar_cosecha(Id,L)
               }
           }
       }.

// Hecho por Chema: el reenvío de agree antes de ok permite recuperar ambas
// respuestas incluso cuando se perdió la primera aceptación.
+!repetir_cosecha(Id) //comunica el estado de una solicitud de cosecha previa
    <- if (reserva_cosecha_cierre(Id,Estado)) {
           .send(ag_cultivo,inform,cierre_cosecha(Id,Estado))
       } elif (reserva_cosecha_estado(Id,devolviendo)) {
           .send(ag_cultivo,inform,devolucion_cosecha(Id))
       } elif (reserva_cosecha_estado(Id,reservando)) {
           .send(ag_cultivo,agree,reserva_cosecha(Id))
       } elif (reserva_cosecha_respuesta(Id,Acto,Contenido)) {
           if (Acto == inform) { .send(ag_cultivo,agree,reserva_cosecha(Id)) }
           .send(ag_cultivo,Acto,Contenido);
           if (Acto == refuse | Acto == failure) {
               .send(ag_cultivo,inform,espera_cosecha(Id,5000))
           }
       }.

// Hecho por Chema: cada adquisición confirmada queda anotada por solicitud.
// La exclusión de la intención evita intercalar otra reserva en este gestor.
@reservar_cosecha[atomic]
+!reservar_cosecha(Id,L)
    <- for (.member(recurso(T,N),L)) {
        //    T::reservar(N);
           !reservar_por_tipo(cosecha(Id), T, N);
           +unidades_reservadas(Id,T,N)
       }
       -reserva_cosecha_estado(Id,_); +reserva_cosecha_estado(Id,asignada);
       .print("[Cosecha] Lote reservado ",Id,": ",L);
       +reserva_cosecha_respuesta(Id,inform,reserva_cosecha(Id,ok,L));
       !repetir_cosecha(Id).

// Hecho por Chema: antes de comunicar un fallo se deshacen las adquisiciones.
-!reservar_cosecha(Id,_)[error_msg(Motivo)]
    <- -reserva_cosecha_estado(Id,_); +reserva_cosecha_estado(Id,devolviendo);
       .send(ag_cultivo,inform,devolucion_cosecha(Id));
       +reserva_cosecha_fallo(Id,Motivo);
       !!devolver_cosecha(Id,fallo_reserva).

// Hecho por Chema: sólo el primer resultado inicia el cierre.
// La maquinaria se devuelve tanto al cosechar como al fallar la parcela.
@resultado_recibido_cosecha[atomic]
+!kqml_received(ag_cultivo,Acto,resultado_cosecha(Id,Resultado),_)
    : reserva_cosecha_estado(Id,asignada)
      & ((Acto == inform & Resultado == cosechada) | Acto == failure)
    <- if (Acto == inform) { Estado = cosechada } else { Estado = fallo_cosecha }
       -reserva_cosecha_estado(Id,_); +reserva_cosecha_estado(Id,devolviendo);
       .print("[Cosecha] Resultado recibido ",Id," ",Estado);
       !!devolver_cosecha(Id,Estado).

// Hecho por Chema: el cierre guardado permite recuperar una confirmación perdida.
+!kqml_received(ag_cultivo,_,resultado_cosecha(Id,_),_)
    : reserva_cosecha_cierre(Id,Estado)
    <- .send(ag_cultivo,inform,cierre_cosecha(Id,Estado)).
+!kqml_received(ag_cultivo,_,resultado_cosecha(_,_),_).

@devolver_cosecha[atomic]
+!devolver_cosecha(Id,Estado)
    <- if (Estado == cosechada) {
           ?reserva_cosecha_peticion(Id,P,_,L);
           ?P::area(Area);
           !devolver_maquinas(cosecha(Id), L, Area)
       } else { !devolver_maquinas(cosecha(Id), [], 0) }
       for (unidades_reservadas(Id,T,N)) {
           -unidades_reservadas(Id,T,N)
       }
       -reserva_cosecha_estado(Id,_); +reserva_cosecha_estado(Id,cerrada);
       .print("[Cosecha] Recursos devueltos ",Id);
       if (Estado == fallo_reserva) {
           ?reserva_cosecha_fallo(Id,Motivo);
           +reserva_cosecha_respuesta(Id,failure,reserva_cosecha(Id,fallo_reserva(Motivo)));
           !repetir_cosecha(Id)
       } else {
           +reserva_cosecha_cierre(Id,Estado);
           .send(ag_cultivo,inform,cierre_cosecha(Id,Estado))
       }.

// Hecho por Chema: una devolución fallida conserva sus apuntes y se reintenta
// hasta completar el cierre, sin liberar dos veces los recursos ya devueltos.
-!devolver_cosecha(Id,Estado)[error_msg(Motivo)]
    <- .print("[Cosecha] Devolución pendiente ",Id,": ",Motivo);
       .send(ag_cultivo,inform,devolucion_cosecha(Id));
       !!reintentar_devolucion_cosecha(Id,Estado).

// Hecho por Chema: esperar en otra intención permite atender otras parcelas.
+!reintentar_devolucion_cosecha(Id,Estado)
    <- .wait(5000);
       !devolver_cosecha(Id,Estado).

// Un contenido ilegible puede carecer de Id propio. Se conserva el identificador del mensaje.
peticion_de_siembra(solicitud_siembra(_,_,_,_)).

// Hecho por Chema: las peticiones de siembra tienen su propio receptor.
+!kqml_received(ag_cultivo, request, Contenido, MsgId)
    : not peticion_de_siembra(Contenido)
    <- .send(ag_cultivo, not_understood, reserva_cosecha(MsgId, se_esperaba_solicitud_cosecha)).
