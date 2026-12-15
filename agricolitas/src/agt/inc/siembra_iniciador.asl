// Hecho por Chema: esperar al enlace de riego y a la confirmación de los gestores.
// Cada parcela conserva su elección durante los reintentos.
// Estados: solicitada, aceptada, ejecutando, cerrando, esperando y bloqueada.
secuencia_siembra(0).
parcela_sembrable(P) :- parcela_habilitada(P) & P::cultivo("ninguno") & P::cultivable(true) & P::area(A) & A > 0.

+P::cultivo("ninguno") <- !intentar_siembra(P).
+P::cultivable(true) <- !intentar_siembra(P).
+P::arable(_) <- !intentar_siembra(P).

+!revisar_siembra //mira si se puede sembrar
    <- for (P::cultivo("ninguno")) { !intentar_siembra(P) }.

// Hecho por Chema: la siembra espera también la devolución del lote de cosecha.
@abrir_siembra[atomic] //intenta realizar siembra
+!intentar_siembra(P)
    : parcela_sembrable(P) & not siembra_activa(P,_) & not cosecha_activa(P,_)
    <- if (not cultivo_elegido(P,_)) {
           .random(Azar);
           Indice = math.floor(Azar * 3);
           .nth(Indice, ["maiz","trigo","cebada"], Cultivo);
           +cultivo_elegido(P,Cultivo)
       }
       ?cultivo_elegido(P,C);
       ?P::area(Area);
       ?lote_siembra(P,C,Area,Lista);
       ?secuencia_siembra(N);
       Nuevo = N + 1;
       -+secuencia_siembra(Nuevo);
       Id = siembra(Nuevo);
       +siembra_activa(P,Id);
       +siembra_peticion(Id,P,C,Lista);
       +siembra_estado(Id,solicitada);
       !traza_siembra(Id, solicitud_siembra(Id,P,C,Lista));
       .send(ag_recursos,request,solicitud_siembra(Id,P,C,Lista));
       !!vigilar_siembra(Id).
+!intentar_siembra(_).

// Recupera respuestas perdidas con el mismo identificador y contenido.
+!vigilar_siembra(Id) //supervisa cada 10 segundos el estado de la siembra (posibles fallos o lo que pueda pasar)
    <- .wait(10000);
       if (siembra_peticion(Id,P,C,L) & siembra_activa(P,Id)
           & (siembra_estado(Id,solicitada) | siembra_estado(Id,aceptada)
              | (siembra_estado(Id,esperando) & not siembra_temporizador(Id)))) {
           .send(ag_recursos,request,solicitud_siembra(Id,P,C,L));
           !!vigilar_siembra(Id)
       } elif (siembra_estado(Id,ejecutando)) {
           !!vigilar_siembra(Id)
       } elif (siembra_estado(Id,cerrando) & siembra_resultado(Id,Acto,Contenido)) {
           .send(ag_recursos,Acto,Contenido);
           !!vigilar_siembra(Id)
       }.

@siembra_aceptada[atomic] //peticion siembra aceptada
+!kqml_received(ag_recursos,agree,reserva_siembra(Id),_)
    : siembra_estado(Id,solicitada)
    <- -siembra_estado(Id,_); +siembra_estado(Id,aceptada);
       !traza_siembra(Id,"Recursos: petición aceptada").

// Sólo la confirmación completa, correlacionada y aceptada autoriza a sembrar.
@siembra_confirmada[atomic] //todos los recursos disponibles
+!kqml_received(ag_recursos,inform,reserva_siembra(Id,ok,L),_)
    : siembra_estado(Id,aceptada) & siembra_peticion(Id,P,C,L)
    <- -siembra_estado(Id,_); +siembra_estado(Id,ejecutando);
       !!ejecutar_siembra(Id,P,C,L).

+!ejecutar_siembra(Id,P,C,L)
    <- !temporizar_labor(siembra,Id,P,C,L);
       ?siembra_activa(P,Id); ?siembra_estado(Id,ejecutando);
       ?parcela_sembrable(P);
       P::prepararYSembrar(C);
       !terminar_siembra(Id,inform,resultado_siembra(Id,sembrada)).

-!ejecutar_siembra(Id,_,_,_)[error_msg(Motivo)]
    <- !terminar_siembra(Id,failure,resultado_siembra(Id,Motivo)).

@resultado_siembra[atomic] //devuelve resultado siembra
+!terminar_siembra(Id,Acto,Contenido)
    <- -labor_en_curso(Id,_,_,_,_,_,_,_);
       +siembra_resultado(Id,Acto,Contenido);
       -siembra_estado(Id,_); +siembra_estado(Id,cerrando);
       .send(ag_recursos,Acto,Contenido);
       !traza_siembra(Id,Contenido).

// Rechazo y plazo pueden llegar en cualquier orden.
@rechazo_siembra[atomic] //gestionar los rechazos o fallos de una solicitud de siembra y decidir si se debe volver a intentar o bloquear la solicitud.
+!kqml_received(ag_recursos,Acto,reserva_siembra(Id,Motivo),_)
    : siembra_peticion(Id,_,_,_) & (siembra_estado(Id,solicitada) | siembra_estado(Id,aceptada))
      & (Acto == refuse | Acto == failure | Acto == not_understood)
    <- if (Acto == not_understood) { -siembra_estado(Id,_); +siembra_estado(Id,bloqueada) }
       else { -siembra_estado(Id,_); +siembra_estado(Id,esperando) }
       !traza_siembra(Id,Motivo);
       !programar_siembra(Id).

@plazo_siembra[atomic] //recibe el tiempo de espea
+!kqml_received(ag_recursos,inform,espera_siembra(Id,Ms),_)
    : siembra_peticion(Id,_,_,_) & .number(Ms) & Ms > 0
    <- -siembra_plazo(Id,_); +siembra_plazo(Id,Ms);
       !programar_siembra(Id).

+!programar_siembra(Id) //comprueba si se puede programar el reintento de la siembra
    : siembra_estado(Id,esperando) & siembra_plazo(Id,Ms) & not siembra_temporizador(Id)
    <- +siembra_temporizador(Id);
       !!reintentar_siembra(Id,Ms).
+!programar_siembra(_).

+!reintentar_siembra(Id,Ms) //reintenta la siembra
    <- .wait(Ms);
       ?siembra_peticion(Id,P,_,_);
       -siembra_activa(P,Id);
       -siembra_estado(Id,_); +siembra_estado(Id,terminada);
       if (parcela_sembrable(P)) { !intentar_siembra(P) }
       else { -cultivo_elegido(P,_) }.

// La parcela permanece ocupada hasta que Recursos confirme todas las devoluciones.
@cierre_siembra[atomic]
+!kqml_received(ag_recursos,inform,cierre_siembra(Id,Estado),_)
    : siembra_estado(Id,cerrando) & siembra_peticion(Id,P,_,_)
    <- -siembra_activa(P,Id);
       -siembra_estado(Id,_); +siembra_estado(Id,terminada);
       !traza_siembra(Id,Estado);
       if (Estado == sembrada) { -cultivo_elegido(P,_) }
       elif (parcela_sembrable(P)) {
           +siembra_activa(P,Id);
           -siembra_estado(Id,_); +siembra_estado(Id,esperando);
           -siembra_plazo(Id,_); +siembra_plazo(Id,5000);
           !programar_siembra(Id)
       } else { -cultivo_elegido(P,_) }.

// Duplicados y respuestas tardías de solicitudes conocidas ya procesadas.
+!kqml_received(ag_recursos,agree,reserva_siembra(_),_).
+!kqml_received(ag_recursos,inform,reserva_siembra(_,ok,_),_).
+!kqml_received(ag_recursos,inform,cierre_siembra(_,_),_).
// Un rechazo repetido conserva la espera ya programada para esa solicitud.
+!kqml_received(ag_recursos,Acto,reserva_siembra(Id,_),_)
    : siembra_peticion(Id,_,_,_)
      & (Acto == refuse | Acto == failure | Acto == not_understood).

+!traza_siembra(Id,Detalle)
    <- .term2string(Id,Clave);
       .term2string(Detalle,Texto);
       monitor::registrarEvento(Clave,Texto).
