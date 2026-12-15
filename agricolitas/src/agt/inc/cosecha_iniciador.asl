// Hecho por Chema: cada parcela conserva una sola cosecha activa hasta devolver el lote.
secuencia_cosecha(0).
parcela_cosechable(P) :- P::cosechable(true) & P::cultivo(C) & C \== "ninguno".

+P::cosechable(true) <- !intentar_cosecha(P). 
+!revisar_cosecha <- for (P::cosechable(true)) { !intentar_cosecha(P) }.

@abrir_cosecha[atomic] //hace una cosecha
+!intentar_cosecha(P)
    : parcela_cosechable(P) & not cosecha_activa(P,_)
    <- ?secuencia_cosecha(N);
       Nuevo = N + 1;
       -+secuencia_cosecha(Nuevo);
       !solicitar_cosecha(cosecha(Nuevo),P).
+!intentar_cosecha(_).

// Hecho por Chema: el objetivo local calcula y guarda el mismo lote que se envía.
@solicitud_nueva[atomic]
+!solicitar_cosecha(Id,P) //mira los recursos necesarios
    : .ground(Id) & .atom(P) & parcela_cosechable(P)
      & not cosecha_activa(P,_) & not cosecha_peticion(Id,_,_,_)
    <- ?P::cultivo(C);
       if (P::area(Area) & lote_cosecha(C,Area,L)) {
           +cosecha_activa(P,Id);
           +cosecha_peticion(Id,P,C,L);
           +cosecha_estado(Id,solicitada);
           !mostrar_solicitud_cosecha(Id,P,C,L);
           +solicitud_pendiente(Id,P,C,L);
           !traza_cosecha(Id,solicitud_cosecha(Id,P,C,Area,L));
           .send(ag_recursos,request,solicitud_cosecha(Id,P,C,L));
           !!vigilar_cosecha(Id)
       } else {
           .print("[Cosecha] Faltan requisitos o superficie válida para ",P," cultivo ",C);
           !traza_cosecha(Id,datos_invalidos(P,C))
       }.
+!solicitar_cosecha(_,_).

// Hecho por Chema: los reenvíos conservan identificador y contenido.
+!vigilar_cosecha(Id) //vigila que no se cuelgue el proceso de cosecha
    <- .wait(10000);
       if (cosecha_peticion(Id,P,C,L) & cosecha_activa(P,Id)
           & (cosecha_estado(Id,solicitada) | cosecha_estado(Id,aceptada)
              | cosecha_estado(Id,devolviendo))) {
           .send(ag_recursos,request,solicitud_cosecha(Id,P,C,L));
           !!vigilar_cosecha(Id)
       } elif (cosecha_estado(Id,ejecutando)) {
           !!vigilar_cosecha(Id)
       } elif (cosecha_estado(Id,cerrando) & cosecha_resultado(Id,Acto,Contenido)) {
           .send(ag_recursos,Acto,Contenido);
           !!vigilar_cosecha(Id)
       }.

@aceptacion_cosecha[atomic] //recibe aceptacion cosecha
+!kqml_received(ag_recursos,agree,reserva_cosecha(Id),_)
    : cosecha_estado(Id,solicitada)
    <- -cosecha_estado(Id,_); +cosecha_estado(Id,aceptada);
       +solicitud_aceptada(Id).

@confirmacion_cosecha[atomic] //Confirma la cosecha
+!kqml_received(ag_recursos,inform,reserva_cosecha(Id,ok,L),_)
    : cosecha_estado(Id,aceptada) & cosecha_peticion(Id,P,C,L)
    <- -cosecha_estado(Id,_); +cosecha_estado(Id,ejecutando);
       +asignacion_cosecha(Id,P,L);
       !!cosechar_parcela(Id,P,C,L).

// Hecho por Chema: se comprueba el cultivo esperado antes de realizar la operación.
+!cosechar_parcela(Id,P,C,L) //se cosecha la parcela
    <- !temporizar_labor(cosecha,Id,P,C,L);
       ?cosecha_activa(P,Id); ?cosecha_estado(Id,ejecutando);
       ?P::cultivo(C); ?parcela_cosechable(P);
       P::cosechar(C);
       +resultado_cosecha(Id,cosechada);
       !terminar_cosecha(Id,inform,resultado_cosecha(Id,cosechada)).
-!cosechar_parcela(Id,P,_,_)[error_msg(Motivo)]
    <- +resultado_cosecha(Id,fallo_parcela(P,Motivo));
       !terminar_cosecha(Id,failure,resultado_cosecha(Id,Motivo)).

@resultado_cosecha_guardado[atomic] //calcula lo que se ha recogido
+!terminar_cosecha(Id,Acto,Contenido)
    <- -labor_en_curso(Id,_,_,_,_,_,_,_);
       +cosecha_resultado(Id,Acto,Contenido);
       -cosecha_estado(Id,_); +cosecha_estado(Id,cerrando);
       !traza_cosecha(Id,Contenido);
       .send(ag_recursos,Acto,Contenido).

// Hecho por Chema: un duplicado de la asignación recupera el resultado guardado.
+!kqml_received(ag_recursos,inform,reserva_cosecha(Id,ok,L),_)
    : cosecha_peticion(Id,_,_,L) & cosecha_resultado(Id,Acto,Contenido)
    <- .send(ag_recursos,Acto,Contenido).

@devolucion_pendiente_cosecha[atomic] //no hay suficientes recursos
+!kqml_received(ag_recursos,inform,devolucion_cosecha(Id),_)
    : cosecha_estado(Id,aceptada) | cosecha_estado(Id,solicitada)
    <- -cosecha_estado(Id,_); +cosecha_estado(Id,devolviendo);
       !traza_cosecha(Id,"Devolución pendiente tras fallo de reserva").

// Hecho por Chema: se espera cinco segundos antes de otra petición con otro Id.
@rechazo_cosecha[atomic] //se rechaza la cosecha
+!kqml_received(ag_recursos,Acto,reserva_cosecha(Id,Motivo),_)
    : cosecha_peticion(Id,_,_,_) & (cosecha_estado(Id,solicitada)
      | cosecha_estado(Id,aceptada) | cosecha_estado(Id,devolviendo))
      & (Acto == refuse | Acto == failure | Acto == not_understood)
    <- -solicitud_pendiente(Id,_,_,_); -solicitud_aceptada(Id);
       +resultado_cosecha(Id,terminado(Acto,Motivo));
       if (Acto == not_understood) {
           -cosecha_estado(Id,_); +cosecha_estado(Id,bloqueada)
       } else {
           -cosecha_estado(Id,_); +cosecha_estado(Id,esperando);
           !traza_cosecha(Id,"Espera por recursos; reintento en cinco segundos");
           !!reintentar_cosecha(Id)
       }.

+!reintentar_cosecha(Id) //reintenta cosechar
    <- .wait(5000);
       ?cosecha_peticion(Id,P,_,_);
       -cosecha_activa(P,Id);
       -cosecha_estado(Id,_); +cosecha_estado(Id,terminada);
       if (parcela_cosechable(P)) { !intentar_cosecha(P) }
       elif (parcela_sembrable(P)) { !intentar_siembra(P) }.

// Hecho por Chema: sólo el cierre de Recursos permite volver a sembrar.
@cierre_cosecha_confirmado[atomic] //devuelve recursos
+!kqml_received(ag_recursos,inform,cierre_cosecha(Id,Estado),_)
    : cosecha_estado(Id,cerrando) & cosecha_peticion(Id,P,_,_)
    <- -solicitud_pendiente(Id,_,_,_); -solicitud_aceptada(Id);
       -cosecha_activa(P,Id);
       -cosecha_estado(Id,_); +cosecha_estado(Id,terminada);
       !traza_cosecha(Id,cierre_cosecha(Id,Estado));
       .term2string(Id,Clave);
       .term2string(Estado,EstadoTexto);
       monitor::actualizarSolicitud(Clave,EstadoTexto,"Recursos devueltos");
       if (Estado == cosechada) { !intentar_siembra(P) }
       else {
           +cosecha_activa(P,Id);
           -cosecha_estado(Id,_); +cosecha_estado(Id,esperando);
           !!reintentar_cosecha(Id)
       }.

// Hecho por Chema: respuestas tardías o duplicadas no repiten la recolección.
+!kqml_received(ag_recursos,agree,reserva_cosecha(_),_).
+!kqml_received(ag_recursos,inform,reserva_cosecha(_,ok,_),_).
+!kqml_received(ag_recursos,inform,cierre_cosecha(_,_),_).
+!kqml_received(ag_recursos,inform,devolucion_cosecha(_),_).
+!kqml_received(ag_recursos,inform,espera_cosecha(_,_),_).
+!kqml_received(ag_recursos,Acto,reserva_cosecha(_,_),_)
    : Acto == refuse | Acto == failure | Acto == not_understood.

+!traza_cosecha(Id,Detalle)
    <- .term2string(Id,Clave);
       .term2string(Detalle,Texto);
       .print("[Cosecha] ",Clave," ",Texto);
       monitor::registrarEvento(Clave,Texto).
