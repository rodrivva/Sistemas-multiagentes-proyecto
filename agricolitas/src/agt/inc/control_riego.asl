// Cada activación tiene otra sesión. Los números de muestra son crecientes
// y se comparan por sensor para que un retraso de red no revierta su lectura.
// Mantener las consultas meteorológicas del gestor con la lectura de la sesión activa.
status(S) :- estacion_riego(_,S).
medicion(T,P,V,L,H) :- estacion_riego(E,"activa") & clima_riego(E,_,T,P,V,L,H).

@estado_riego[atomic]
+!kqml_received(A, inform, estado_meteorologia(E,S), _) : proveedor(A,"meteorologia")
    <- if (not (estacion_riego(Anterior,_) & Anterior >= E)) {
           -estacion_riego(_,_); +estacion_riego(E,S);
           for (P::id(_)) { !evaluar_riego(P) }
       }.

@clima_riego[atomic]
+!kqml_received(A, inform, medicion_meteorologica(E,N,T,P,V,L,H), _) : proveedor(A,"meteorologia")
    <- if (not (clima_riego(_,Prev,_,_,_,_,_) & Prev >= N)) {
           -clima_riego(_,_,_,_,_,_,_); +clima_riego(E,N,T,P,V,L,H);
           for (Parcela::id(_)) { !evaluar_riego(Parcela) }
       }.

@aviso_suelo[atomic]
+!kqml_received(A,inform,cambio_suelo(Id,E,_),_) : proveedor(A,"meteorologia") & estacion_riego(E,"activa")
    <- for (P::id(Id)) { !evaluar_riego(P) }.

@consultar_para_riego[atomic]
+!evaluar_riego(P) : P::id(Id) & P::regado(R)
    <- -pendiente_suelo(Id,_);
       if (puede_regar(P,E,_) & proveedor(A,"humedad_suelo")) {
           if (consulta_anterior(Q)) { -consulta_anterior(Q); Nueva = Q+1 } else { Nueva = 1 }
           +consulta_anterior(Nueva); +pendiente_suelo(Id,Nueva);
           .send(A,request,consultar_suelo(Id,E,Nueva))
       } elif (R == true) { P::finRiego }.
+!evaluar_riego(_).

@resolver_suelo[atomic]
+!kqml_received(A,inform,respuesta_suelo(Id,E,Q,_,H),_)
    : proveedor(A,"humedad_suelo") & pendiente_suelo(Id,Q) & P::id(Id) & puede_regar(P,E,C)
    <- -pendiente_suelo(Id,Q);
       if (P::regado(false) & iniciar_riego(C,H)) { P::regar }
       elif (P::regado(true) & detener_riego(C,H)) { P::finRiego }.

@sin_lectura[atomic]
+!kqml_received(A,inform,sin_suelo(Id,E,Q),_)
    : proveedor(A,"humedad_suelo") & pendiente_suelo(Id,Q) & P::id(Id)
    <- -pendiente_suelo(Id,Q); if (P::regado(true)) { P::finRiego }.
