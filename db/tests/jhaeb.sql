DECLARE
v_res_1         NUMBER;

BEGIN
    registrar_evaluacion(
        p_calificacion    => 3,
        p_indiceSeguridad => 1, 
        p_comentario      => 'amelie super wow.',
        p_docIdentidad    => 'V-28111222',
        p_codResena       => v_res_1,
        p_nombreR         => 'Circuito Historico Libertador',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital'
    );
END;
/
COMMIT;