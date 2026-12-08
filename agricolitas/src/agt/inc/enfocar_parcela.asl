// Hecho por Chema: resolver el namespace antes de enfocar el artefacto.
+!enfocar_alta(K,Nombre,Id)
    <- ?joined(w,W);
       lookupArtifact(Nombre,A)[wid(W)];
       .term2string(P,Nombre);
       if (not P::id(Id)) { P::focus(A)[wid(W)] }
       ?P::id(Id); ?P::area(_); ?P::estado_cultivo(_);
       monitor::confirmarAlta(K).

-!enfocar_alta(K,Nombre,Id)
    <- .wait(1000); !enfocar_alta(K,Nombre,Id).
