       IDENTIFICATION DIVISION.
       PROGRAM-ID. KEYS.
      * The console's keyboard, seen from above: rows of keys in a
      * grey case, cream letters and a red key to get the machine's
      * attention. A key goes down now and then, as if somebody were
      * there.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 U                        COMP-1.
       01 V                        COMP-1.
       01 KEY-COL                  COMP-1.
       01 KEY-ROW                  COMP-1.
       01 IN-U                     COMP-1.
       01 IN-V                     COMP-1.
       01 EDGE                     COMP-1.
       01 LUCK                     COMP-1.
       01 KEY-I                    COMP-1.
       01 KEY-J                    COMP-1.
       01 LENGTH-OF                COMP-1.
       LINKAGE SECTION.
       COPY HALL.
       COPY SURFACE.
       COPY LIGHTS.
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
       PROCEDURE DIVISION USING SPOT FACING GRAIN TEXTURE-AT
                                COLOR-OUT.
       MAIN-LINE.
           MOVE TEX-U TO U
           MOVE TEX-V TO V
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
           MOVE 0 TO METALNESS GLOW-R GLOW-G GLOW-B
           MOVE 1 TO OCCLUSION
           MOVE 0.14 TO ALBEDO-R ALBEDO-G
           MOVE 0.15 TO ALBEDO-B
           MOVE 0.5 TO ROUGHNESS
           COMPUTE KEY-COL = (U - 0.03) / 0.03
           COMPUTE KEY-ROW = (V - 0.025) / 0.03
           IF KEY-COL > 0 AND KEY-COL < 14.6 AND KEY-ROW > 0
              AND KEY-ROW < 4.4
               COMPUTE IN-U = KEY-COL - FUNCTION INTEGER(KEY-COL)
               COMPUTE IN-V = KEY-ROW - FUNCTION INTEGER(KEY-ROW)
               COMPUTE EDGE = FUNCTION MIN(FUNCTION MIN(IN-U, 1 - IN-U),
                              FUNCTION MIN(IN-V, 1 - IN-V))
               IF EDGE > 0.08
                   COMPUTE KEY-I = FUNCTION INTEGER(KEY-COL)
                   COMPUTE KEY-J = FUNCTION INTEGER(KEY-ROW)
                   COMPUTE LUCK = FUNCTION MOD(KEY-I * 1103
                                  + KEY-J * 2269 + 37, 4093)
                   COMPUTE LUCK = FUNCTION MOD(LUCK * LUCK
                                  + KEY-I * 17, 4093) / 4093
                   MOVE 0.55 TO ALBEDO-R
                   MOVE 0.52 TO ALBEDO-G
                   MOVE 0.45 TO ALBEDO-B
                   MOVE 0.45 TO ROUGHNESS
                   IF LUCK < 0.12
                       MOVE 0.3 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   END-IF
                   IF FUNCTION INTEGER(KEY-COL) = 13
                      AND FUNCTION INTEGER(KEY-ROW) = 3
                       MOVE 0.55 TO ALBEDO-R
                       MOVE 0.05 TO ALBEDO-G ALBEDO-B
                   END-IF
      *            The top of a key is dished, so it shades.
                   COMPUTE OCCLUSION = 0.75 + EDGE * 0.5
                   IF FUNCTION MOD(CLOCK * 7 + LUCK * 40, 23) < 0.15
                       COMPUTE OCCLUSION = OCCLUSION * 0.5
                   END-IF
               ELSE
                   MOVE 0.02 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.4 TO OCCLUSION
               END-IF
           END-IF
           PERFORM LIGHT-THE-SURFACE
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

       COPY ROOMLIGHT.
