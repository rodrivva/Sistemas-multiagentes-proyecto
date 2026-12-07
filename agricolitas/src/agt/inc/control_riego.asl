// Cada activación tiene otra sesión. Los números de muestra son crecientes
// y se comparan por sensor para que un retraso de red no revierta su lectura.
// Mantener las consultas meteorológicas del gestor con la lectura de la sesión activa.
status(S) :- estacion_riego(_,S).
medicion(T,P,V,L,H) :- estacion_riego(E,"activa") & clima_riego(E,_,T,P,V,L,H).

@estado_riego[atomic]
+!kqml_received(ag_ambiente, inform, estado_meteorologia(E,S), _)
    <- if (not (estacion_riego(Anterior,_) & Anterior >= E)) {
           -estacion_riego(_,_); +estacion_riego(E,S);
           for (P::id(_)) { !evaluar_riego(P) }
       }.

@clima_riego[atomic]
+!kqml_received(ag_ambiente, inform, medicion_meteorologica(E,N,T,P,V,L,H), _)
    <- if (not (clima_riego(_,Prev,_,_,_,_,_) & Prev >= N)) {
           -clima_riego(_,_,_,_,_,_,_); +clima_riego(E,N,T,P,V,L,H);
           for (Parcela::id(_)) { !evaluar_riego(Parcela) }
       }.

@suelo_riego[atomic]
+!kqml_received(ag_ambiente, inform, lectura_suelo(E,N,Id,H), _)
    <- if (not (suelo_riego(Id,_,Prev,_) & Prev >= N)) {
           -suelo_riego(Id,_,_,_); +suelo_riego(Id,E,N,H);
           for (Parcela::id(Id)) { !evaluar_riego(Parcela) }
       }.

// Solo se usan datos del periodo activo. Sin ellos, o sin cultivo en
// crecimiento, se apaga el riego. Entre los límites se conserva su estado.
@controlar_parcela[atomic]
+!evaluar_riego(P)
    : P::id(Id) & P::regado(R)
    <- if (estacion_riego(E,"activa") & clima_riego(E,_,_,_,_,0,_)
           & suelo_riego(Id,E,_,H) & P::cosechable(false)
           & P::cultivo(C) & humedad_suelo_cultivo(C,Min,Max)) {
           if (R == false & H < Min) { P::regar }
           elif (R == true & H >= Max) { P::finRiego }
       } elif (R == true) { P::finRiego }.
+!evaluar_riego(_).
