// Cada tipo de recurso identifica un lote físico mediante su namespace en el .jcm.
lote_valido([]).
lote_valido([recurso(Tipo, N)|Resto]) :-
    .atom(Tipo) & .number(N) & N > 0 & N <= 2147483647 & N == math.floor(N)
    & not .member(recurso(Tipo, _), Resto) & lote_valido(Resto).

unidades_cosecha(Tipo, D) :- Tipo::status("operativa") & Tipo::disponibles(D).
unidades_cosecha(Tipo, 0) :- Tipo::status("mantenimiento").
unidades_cosecha(Tipo, D) :- Tipo::cantidad(D).
unidades_cosecha(Tipo, 0) :- not Tipo::disponibles(_) & not Tipo::cantidad(_).

@evaluar_cosecha[atomic]
+!kqml_received(ag_cultivo, request, solicitud_cosecha(Id, Parcela, Cultivo, Lista), MsgId)
    <- if (not .ground(Id)) {
           .send(ag_cultivo, not_understood, reserva_cosecha(MsgId, identificador_invalido))
       } elif (not .atom(Parcela)) {
           .send(ag_cultivo, not_understood, reserva_cosecha(Id, parcela_invalida))
       } elif (not .string(Cultivo)) {
           .send(ag_cultivo, not_understood, reserva_cosecha(Id, cultivo_invalido))
       } elif (not .ground(Lista) | not .list(Lista) | Lista == [] | not lote_valido(Lista)) {
           .send(ag_cultivo, not_understood, reserva_cosecha(Id, lista_de_recursos_invalida))
       } elif (peticion_cosecha(Id, Parcela, Cultivo, Lista) & respuesta_cosecha(Id, Acto, Contenido)) {
           .send(ag_cultivo, Acto, Contenido)
       } elif (peticion_cosecha(Id, _, _, _)) {
           .send(ag_cultivo, not_understood, reserva_cosecha(Id, identificador_reutilizado))
       } else {
           +peticion_cosecha(Id, Parcela, Cultivo, Lista);
           if (.member(recurso(Tipo, N), Lista) & unidades_cosecha(Tipo, D) & D < N) {
               !responder_cosecha(Id, refuse, reserva_cosecha(Id, insuficiente(Tipo, N, D)))
           } else {
               !responder_cosecha(Id, agree, reserva_cosecha(Id));
               !!reservar_lote(Id, Lista)
           }
       }.

// Un contenido ilegible puede carecer de Id propio. Se conserva el identificador del mensaje.
peticion_de_siembra(solicitud_siembra(_,_,_,_)).

// Hecho por Chema: las peticiones de siembra tienen su propio receptor.
+!kqml_received(ag_cultivo, request, Contenido, MsgId)
    : not peticion_de_siembra(Contenido)
    <- .send(ag_cultivo, not_understood, reserva_cosecha(MsgId, se_esperaba_solicitud_cosecha)).

@guardar_respuesta_cosecha[atomic]
+!responder_cosecha(Id, Acto, Contenido)
    <- -respuesta_cosecha(Id, _, _);
       +respuesta_cosecha(Id, Acto, Contenido);
       .send(ag_cultivo, Acto, Contenido).

+!reservar_lote(Id, Lista)
    <- for (.member(recurso(Tipo, N), Lista)) {
           if (Tipo::cantidad(_)) {
               Tipo::consumir(N)
           } else {
               Tipo::reservar(N)
           }
           +unidades_reservadas(Id, Tipo, N)
       }
       !responder_cosecha(Id, inform, reserva_cosecha(Id, ok, Lista)).

-!reservar_lote(Id, _)[error_msg(Motivo)]
    <- for (unidades_reservadas(Id, Tipo, N)) {
           if (Tipo::cantidad(_)) {
               Tipo::reponer(N)
           } else {
               Tipo::liberar(N)
           }
           -unidades_reservadas(Id, Tipo, N)
       }
       !responder_cosecha(Id, failure, reserva_cosecha(Id, fallo_reserva(Motivo))).
