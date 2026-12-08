+!suscribir_meteorologia
    <- for (.member(S,["meteorologia","humedad_suelo"])) {
           .df_subscribe(S); .df_search(S,L);
           for (.member(A,L)) { !usar_servicio(A,S) }
       }.
+provider(A,S)[source(df)] : .member(S,["meteorologia","humedad_suelo"]) <- !usar_servicio(A,S).
@usar_servicio[atomic]
+!usar_servicio(A,S) : not proveedor(_,S)
    <- +proveedor(A,S);
       if (S == "meteorologia") { .send(A,subscribe,meteorologia) }.
+!usar_servicio(_,_).
