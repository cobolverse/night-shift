       IDENTIFICATION DIVISION.
       PROGRAM-ID. LIT.
      * The material of a glTF model: metal and roughness, read from
      * its textures and lit by LIGHTING. One CALL for each pixel.
      * MATERIAL and MAPS are written for each material as the model
      * loads: how big its textures are, and its own numbers.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY MATERIAL.
       COPY AMBIENT.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY TEXELS.
       01 BUMP.
          05 BUMP-X                COMP-1.
          05 BUMP-Y                COMP-1.
          05 BUMP-Z                COMP-1.
       01 ACROSS.
          05 AC-X                  COMP-1.
          05 AC-Y                  COMP-1.
          05 AC-Z                  COMP-1.
       01 ALONG.
          05 AL-X                  COMP-1.
          05 AL-Y                  COMP-1.
          05 AL-Z                  COMP-1.
       01 LENGTH-OF                COMP-1.
       LINKAGE SECTION.
       COPY SURFACE.
       COPY MAPS.
       COPY LIGHTS.
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
       PROCEDURE DIVISION USING SPOT FACING GRAIN TEXTURE-AT
                                COLOR-OUT.
       MAIN-LINE.
           PERFORM READ-THE-MATERIAL
           PERFORM FIND-THE-NORMAL
           PERFORM LIGHT-THE-SURFACE
           MOVE SHADE-R TO OUT-R
           MOVE SHADE-G TO OUT-G
           MOVE SHADE-B TO OUT-B
           GOBACK.

      * Colours in a texture are gamma-encoded, so they are decoded
      * before any light is added up.
      * A texture the model doesn't have is white, so it isn't read.
       READ-THE-MATERIAL.
           MOVE 1 TO TEXEL-R TEXEL-G TEXEL-B TEXEL-A
           IF HAS-BASE = 1
               PERFORM SAMPLE-BASE
           END-IF
           COMPUTE ALBEDO-R = TEXEL-R ** 2.2 * BASE-FACTOR-R
           COMPUTE ALBEDO-G = TEXEL-G ** 2.2 * BASE-FACTOR-G
           COMPUTE ALBEDO-B = TEXEL-B ** 2.2 * BASE-FACTOR-B
           MOVE 1 TO TEXEL-R TEXEL-G TEXEL-B TEXEL-A
           IF HAS-ORM = 1
               PERFORM SAMPLE-ORM
           END-IF
           COMPUTE ROUGHNESS = TEXEL-G * ROUGH-FACTOR
           COMPUTE METALNESS = TEXEL-B * METAL-FACTOR
           MOVE 1 TO OCCLUSION
           IF OCCLUSION-IN-ORM = 1
               COMPUTE OCCLUSION = 1 + (TEXEL-R - 1)
                                 * OCCLUSION-STRENGTH
           END-IF
           MOVE 1 TO TEXEL-R TEXEL-G TEXEL-B TEXEL-A
           IF HAS-LAMP = 1
               PERFORM SAMPLE-LAMP
           END-IF
           COMPUTE GLOW-R = TEXEL-R ** 2.2 * GLOW-FACTOR-R
                          * GLOW-STRENGTH
           COMPUTE GLOW-G = TEXEL-G ** 2.2 * GLOW-FACTOR-G
                          * GLOW-STRENGTH
           COMPUTE GLOW-B = TEXEL-B ** 2.2 * GLOW-FACTOR-B
                          * GLOW-STRENGTH.

      * The normal map leans the normal, in the frame the grain and
      * the face's own normal make at this spot.
       FIND-THE-NORMAL.
           COMPUTE LENGTH-OF = FUNCTION SQRT(FACING-X ** 2
                       + FACING-Y ** 2 + FACING-Z ** 2) + 0.000001
           COMPUTE SN-X = FACING-X / LENGTH-OF
           COMPUTE SN-Y = FACING-Y / LENGTH-OF
           COMPUTE SN-Z = FACING-Z / LENGTH-OF
           IF HAS-BUMP = 1
               PERFORM SAMPLE-BUMP
               COMPUTE BUMP-X = (TEXEL-R * 2 - 1) * BUMP-SCALE
               COMPUTE BUMP-Y = (TEXEL-G * 2 - 1) * BUMP-SCALE
               COMPUTE BUMP-Z = TEXEL-B * 2 - 1
               COMPUTE LENGTH-OF = GRAIN-X * SN-X + GRAIN-Y * SN-Y
                                 + GRAIN-Z * SN-Z
               COMPUTE AC-X = GRAIN-X - SN-X * LENGTH-OF
               COMPUTE AC-Y = GRAIN-Y - SN-Y * LENGTH-OF
               COMPUTE AC-Z = GRAIN-Z - SN-Z * LENGTH-OF
               COMPUTE LENGTH-OF = FUNCTION SQRT(AC-X ** 2
                                 + AC-Y ** 2 + AC-Z ** 2)
               IF LENGTH-OF > 0.000001
                   COMPUTE AC-X = AC-X / LENGTH-OF
                   COMPUTE AC-Y = AC-Y / LENGTH-OF
                   COMPUTE AC-Z = AC-Z / LENGTH-OF
                   COMPUTE AL-X = (SN-Y * AC-Z - SN-Z * AC-Y)
                                * GRAIN-W
                   COMPUTE AL-Y = (SN-Z * AC-X - SN-X * AC-Z)
                                * GRAIN-W
                   COMPUTE AL-Z = (SN-X * AC-Y - SN-Y * AC-X)
                                * GRAIN-W
                   COMPUTE SN-X = AC-X * BUMP-X + AL-X * BUMP-Y
                                + SN-X * BUMP-Z
                   COMPUTE SN-Y = AC-Y * BUMP-X + AL-Y * BUMP-Y
                                + SN-Y * BUMP-Z
                   COMPUTE SN-Z = AC-Z * BUMP-X + AL-Z * BUMP-Y
                                + SN-Z * BUMP-Z
                   COMPUTE LENGTH-OF = FUNCTION SQRT(SN-X ** 2
                             + SN-Y ** 2 + SN-Z ** 2) + 0.000001
                   COMPUTE SN-X = SN-X / LENGTH-OF
                   COMPUTE SN-Y = SN-Y / LENGTH-OF
                   COMPUTE SN-Z = SN-Z / LENGTH-OF
               END-IF
           END-IF.

       COPY SAMPLE REPLACING ==SAMPLE-THE-MAP== BY ==SAMPLE-BASE==
           ==THE-MAP-W== BY ==BASE-W== ==THE-MAP-H== BY ==BASE-H==
           ==THE-MAP-TEXEL== BY ==BASE-TEXEL==.
       COPY SAMPLE REPLACING ==SAMPLE-THE-MAP== BY ==SAMPLE-ORM==
           ==THE-MAP-W== BY ==ORM-W== ==THE-MAP-H== BY ==ORM-H==
           ==THE-MAP-TEXEL== BY ==ORM-TEXEL==.
       COPY SAMPLE REPLACING ==SAMPLE-THE-MAP== BY ==SAMPLE-BUMP==
           ==THE-MAP-W== BY ==BUMP-W== ==THE-MAP-H== BY ==BUMP-H==
           ==THE-MAP-TEXEL== BY ==BUMP-TEXEL==.
       COPY SAMPLE REPLACING ==SAMPLE-THE-MAP== BY ==SAMPLE-LAMP==
           ==THE-MAP-W== BY ==LAMP-W== ==THE-MAP-H== BY ==LAMP-H==
           ==THE-MAP-TEXEL== BY ==LAMP-TEXEL==.
       COPY LIGHTING.
