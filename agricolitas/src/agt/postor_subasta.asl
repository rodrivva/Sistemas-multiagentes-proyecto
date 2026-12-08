// Los postores auxiliares sólo se registran para pujar por recursos.
!start.
+!start <- .df_register("postor_subasta").

{ include("inc/subasta_inglesa_participante.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
