@estado_riego[atomic] //se actualiza el estado de riego en nueva medicion
+!kqml_received(A, inform, estado_meteorologia(Id,E,S), _) : proveedor(A,"meteorologia")
    <- if (not (estacion_riego(Id,Anterior,_) & Anterior >= E)) {
           -estacion_riego(Id,_,_); +estacion_riego(Id,E,S);
           for (P::id(Id)) { !evaluar_riego(P) }
       }.

@clima_riego[atomic] //se recibe un nuevo estado de riego y se crea nueva creencia
+!kqml_received(A, inform, medicion_meteorologica(Id,E,N,T,P,V,L,H), _) : proveedor(A,"meteorologia")
    <- if (estacion_riego(Id,E,"activa") & not (clima_riego(Id,_,Prev,_,_,_,_,_) & Prev >= N)) {
           -clima_riego(Id,_,_,_,_,_,_,_); +clima_riego(Id,E,N,T,P,V,L,H);
           for (Parcela::id(Id)) { !evaluar_riego(Parcela) }
       }.

@aviso_suelo[atomic] //recibe un aviso cuando la humedad del suelo cambia
+!kqml_received(A,inform,cambio_suelo(Id,E,_),_) : proveedor(A,"meteorologia") & estacion_riego(Id,E,"activa")
    <- for (P::id(Id)) { !evaluar_riego(P) }.

@consultar_para_riego[atomic] //evalua si se puede regar
+!evaluar_riego(P) : P::id(Id) & P::regado(R)
    <- -pendiente_suelo(Id,_);
       if (puede_regar(P,E,_) & proveedor(A,"humedad_suelo")) {
           if (consulta_anterior(Q)) { -consulta_anterior(Q); Nueva = Q+1 } else { Nueva = 1 }
           +consulta_anterior(Nueva); +pendiente_suelo(Id,Nueva);
           .send(A,request,consultar_suelo(Id,E,Nueva))
       } elif (R == true) { P::finRiego }.
+!evaluar_riego(_).

@resolver_suelo[atomic] //recibir humedad y decidir si regar
+!kqml_received(A,inform,respuesta_suelo(Id,E,Q,_,H),_)
    : proveedor(A,"humedad_suelo") & pendiente_suelo(Id,Q) & P::id(Id) & puede_regar(P,E,C)
    <- -pendiente_suelo(Id,Q);
       if (P::regado(false) & iniciar_riego(C,H)) { P::regar }
       elif (P::regado(true) & detener_riego(C,H)) { P::finRiego }.

@sin_lectura[atomic] //sin lectura de humedad
+!kqml_received(A,inform,sin_suelo(Id,E,Q),_)
    : proveedor(A,"humedad_suelo") & pendiente_suelo(Id,Q) & P::id(Id)
    <- -pendiente_suelo(Id,Q); if (P::regado(true)) { P::finRiego }.

// Descarta respuestas tardias u obsoletas cuando ya cambio la consulta o el estado de la parcela.
+!kqml_received(_, inform, respuesta_suelo(_, _, _, _, _), _).
+!kqml_received(_, inform, sin_suelo(_, _, _), _).
