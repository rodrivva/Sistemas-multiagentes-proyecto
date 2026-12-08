// Test unitario del artefacto voting.Catastrofes y sus efectos sobre el entorno

{ include("tester_agent.asl") }
{ include("$jacamo/templates/common-cartago.asl") }

@[test]
+!test_umbrales_y_efectos_catastrofes
    <- .my_name(Yo);
       createWorkspace("w_test_cat");
       joinWorkspace("w_test_cat", WId);
       makeArtifact("catastrofes", "voting.Catastrofes", [], CatId)[wid(WId)];
       makeArtifact("estacion1", "devices.EstacionMeteorologica", [], EstId)[wid(WId)];
       makeArtifact("riego1", "devices.SistemaRiego", ["p1", "aspersion", 30.0, "06:00-08:00"], RiegoId)[wid(WId)];
       makeArtifact("parcela1", "devices.Parcela", ["p1", 5000.0], ParcId)[wid(WId)];
       makeArtifact("tractor1", "maquinaria.Tractor", [150.0, 2, 5000.0], TracId)[wid(WId)];
       linkArtifacts(ParcId, "riego-port", RiegoId)[wid(WId)];
       linkArtifacts(ParcId, "estacion-port", EstId)[wid(WId)];
       cat::focus(CatId)[wid(WId)];
       est1::focus(EstId)[wid(WId)];
       p1::focus(ParcId)[wid(WId)];
       t1::focus(TracId)[wid(WId)];

       // 1. Umbral 0..19 -> ninguna
       cat::open([0, 20, 40, 60, 80, 100], [Yo], 3000);
       cat::vote(0);
       .wait(100);
       ?cat::catastrofe(Cat1);
       ?cat::result(Res1);
       !assert_equals("ninguna", Cat1);
       !assert_equals(0, Res1);

       // 2. Umbral 20..39 -> sequia_extrema (sobre la unica parcela disponible: parcela1)
       p1::regar;
       cat::open([0, 20, 40, 60, 80, 100], [Yo], 3000);
       cat::vote(20);
       .wait(100);
       ?cat::catastrofe(Cat2);
       ?cat::objetivo_catastrofe(Obj2);
       ?p1::regado(Reg2);
       ?est1::temperatura(Temp2);
       !assert_equals("sequia_extrema", Cat2);
       !assert_equals("parcela1", Obj2);
       !assert_equals(false, Reg2);
       !assert_equals(40.0, Temp2);

       // 3. Umbral 40..59 -> plaga_gamusinos y recuperacion
       p1::prepararYSembrar("maiz");
       cat::open([0, 20, 40, 60, 80, 100], [Yo], 3000);
       cat::vote(40);
       .wait(100);
       ?cat::catastrofe(Cat3);
       ?p1::estado_cultivo(Est3);
       !assert_equals("plaga_gamusinos", Cat3);
       !assert_equals("Afectada por plaga de gamusinos", Est3);
       p1::recuperarDePlaga;
       .wait(50);
       ?p1::estado_cultivo(Est3Rec);
       !assert_equals("En crecimiento", Est3Rec);

       // 4. Umbral 60..79 -> tormenta_electrica (averia maquinaria) y mantenimiento
       cat::open([0, 20, 40, 60, 80, 100], [Yo], 3000);
       cat::vote(60);
       .wait(100);
       ?cat::catastrofe(Cat4);
       ?cat::objetivo_catastrofe(Obj4);
       ?t1::status(St4);
       !assert_equals("tormenta_electrica", Cat4);
       !assert_equals("tractor1", Obj4);
       !assert_equals("mantenimiento", St4);
       t1::hacerMantenimiento;
       .wait(50);
       ?t1::status(St4Rec);
       !assert_equals("operativa", St4Rec);

       // 5. Umbral 80..100 -> meteorito (reinicio total de parcela) y rehabilitacion
       cat::open([0, 20, 40, 60, 80, 100], [Yo], 3000);
       cat::vote(80);
       .wait(100);
       ?cat::catastrofe(Cat5);
       ?p1::cultivo(Cult5);
       ?p1::madurez(Mad5);
       ?p1::arable(Arab5);
       ?p1::cultivable(Cultiv5);
       ?p1::estado_cultivo(Est5);
       !assert_equals("meteorito", Cat5);
       !assert_equals("ninguno", Cult5);
       !assert_equals(0, Mad5);
       !assert_equals(false, Arab5);
       !assert_equals(false, Cultiv5);
       !assert_equals("Impacto de meteorito", Est5);
       p1::habilitarCultivo;
       p1::arar;
       .wait(50);
       ?p1::cultivable(Cultiv5Rec);
       ?p1::arable(Arab5Rec);
       ?p1::estado_cultivo(Est5Rec);
       !assert_equals(true, Cultiv5Rec);
       !assert_equals(true, Arab5Rec);
       !assert_equals("Sin sembrar", Est5Rec);

       // 6. Multiples parcelas disponibles (parcela1 y parcela2) -> elige una de las dos
       makeArtifact("parcela2", "devices.Parcela", ["p2", 5000.0], _Parc2Id)[wid(WId)];
       cat::open([0, 20, 40, 60, 80, 100], [Yo], 3000);
       cat::vote(100);
       .wait(100);
       ?cat::catastrofe(Cat6);
       ?cat::objetivo_catastrofe(Obj6);
       !assert_equals("meteorito", Cat6);
       !assert_true(.member(Obj6, ["parcela1", "parcela2"])).
