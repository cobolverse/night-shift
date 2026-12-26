       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLOOR.
      * The raised floor: square panels 0.6 m a side, worked out
      * pixel by pixel. Each panel has its own wear and shine, a few
      * are perforated to let the cold air up, and the floor knows
      * where the machines stand, because it reads the same floor
      * plan BUILD did: next to a machine it is in shadow.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       01 PANEL-SIZE               COMP-1 VALUE 0.6.
       01 POLISH                   COMP-1 VALUE 0.7.
          88 POLISH-RANGE          VALUE 0 THRU 1.
       78 CELL                     VALUE 0.9.
       LOCAL-STORAGE SECTION.
       COPY SHADING.
       COPY GLOWWORK.
       01 PANEL-X                  COMP-1.
       01 PANEL-Z                  COMP-1.
       01 IN-X                     COMP-1.
       01 IN-Z                     COMP-1.
       01 EDGE                     COMP-1.
       01 LUCK                     COMP-1.
       01 HOLE-X                   COMP-1.
       01 HOLE-Z                   COMP-1.
       01 HOLE                     COMP-1.
       01 CELL-COL                 PIC S9(9) COMP-5.
       01 CELL-ROW                 PIC S9(9) COMP-5.
       01 C-STEP                   PIC S9(9) COMP-5.
       01 R-STEP                   PIC S9(9) COMP-5.
       01 GAP-X                    COMP-1.
       01 GAP-Z                    COMP-1.
       01 NEAREST                  COMP-1.
       01 SHADOW                   COMP-1.
       01 SCUFF                    COMP-1.
       LINKAGE SECTION.
       COPY HALL.
       COPY SURFACE.
       COPY LIGHTS.
      * How tall the machine on each square of the plan is, written
      * by BUILD: 0 where there is only floor.
       01 FOOTPRINT.
          05 FOOT-ROW OCCURS 64 TIMES.
             10 FOOT-CELL OCCURS 64 TIMES.
                15 FOOT-HEIGHT     COMP-1.
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
       PROCEDURE DIVISION USING SPOT FACING GRAIN TEXTURE-AT
                                COLOR-OUT.
       MAIN-LINE.
           PERFORM FIND-THE-PANEL
           PERFORM DRESS-THE-PANEL
           PERFORM FIND-THE-SHADOW
           COMPUTE OCCLUSION = OCCLUSION * SHADOW
           PERFORM LIGHT-THE-SURFACE
           COMPUTE OUT-R = SHADE-R * (0.25 + 0.75 * SHADOW)
           COMPUTE OUT-G = SHADE-G * (0.25 + 0.75 * SHADOW)
           COMPUTE OUT-B = SHADE-B * (0.25 + 0.75 * SHADOW)
           GOBACK.

       FIND-THE-PANEL.
           COMPUTE PANEL-X = FUNCTION INTEGER(SPOT-X / PANEL-SIZE)
           COMPUTE PANEL-Z = FUNCTION INTEGER(SPOT-Z / PANEL-SIZE)
           COMPUTE IN-X = SPOT-X / PANEL-SIZE - PANEL-X
           COMPUTE IN-Z = SPOT-Z / PANEL-SIZE - PANEL-Z
           COMPUTE EDGE = FUNCTION MIN(FUNCTION MIN(IN-X, 1 - IN-X),
                          FUNCTION MIN(IN-Z, 1 - IN-Z)) * PANEL-SIZE
           COMPUTE LUCK = FUNCTION MOD(PANEL-X * 1103
                          + PANEL-Z * 2269 + 37, 4093)
           COMPUTE LUCK = FUNCTION MOD(LUCK * LUCK
                          + PANEL-X * 17, 4093) / 4093.

      * Grey-green vinyl on steel, a hairline of trim between.
      * One panel in seven is perforated, a grid of holes.
       DRESS-THE-PANEL.
           MOVE 0 TO SN-X SN-Z METALNESS GLOW-R GLOW-G GLOW-B
           MOVE 1 TO SN-Y OCCLUSION
           COMPUTE ALBEDO-R = 0.25 + 0.04 * LUCK
           COMPUTE ALBEDO-G = 0.26 + 0.04 * LUCK
           COMPUTE ALBEDO-B = 0.245 + 0.035 * LUCK
           COMPUTE SCUFF = FUNCTION SIN(SPOT-X * 7.3 + SPOT-Z * 2.1)
                 * FUNCTION SIN(SPOT-Z * 5.9 - SPOT-X * 1.7)
           COMPUTE ROUGHNESS = 0.1 + (1 - POLISH) * 0.5
                             + 0.1 * LUCK + 0.05 * SCUFF
           IF LUCK < 0.14
               COMPUTE HOLE-X = IN-X * 12 - FUNCTION INTEGER(IN-X * 12)
                              - 0.5
               COMPUTE HOLE-Z = IN-Z * 12 - FUNCTION INTEGER(IN-Z * 12)
                              - 0.5
               COMPUTE HOLE = HOLE-X * HOLE-X + HOLE-Z * HOLE-Z
               IF HOLE < 0.07 AND EDGE > 0.04
                   MOVE 0.01 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 0.9 TO ROUGHNESS
                   MOVE 0.2 TO OCCLUSION
               ELSE
                   COMPUTE ALBEDO-R = 0.26
                   COMPUTE ALBEDO-G = 0.27
                   COMPUTE ALBEDO-B = 0.28
                   MOVE 0.55 TO METALNESS
                   MOVE 0.38 TO ROUGHNESS
               END-IF
           END-IF
           IF EDGE < 0.006
               MOVE 0.03 TO ALBEDO-R ALBEDO-G ALBEDO-B
               MOVE 0.7 TO ROUGHNESS
               MOVE 0.3 TO OCCLUSION
           ELSE
               IF EDGE < 0.014
      *            The trim round each panel catches the light.
                   MOVE 0.55 TO ALBEDO-R ALBEDO-G ALBEDO-B
                   MOVE 1 TO METALNESS
                   MOVE 0.3 TO ROUGHNESS
               END-IF
           END-IF.

      * How near the nearest machine is, from the floor plan. A
      * machine's foot is its square, less a hand's width all round.
       FIND-THE-SHADOW.
           COMPUTE CELL-COL = FUNCTION INTEGER(SPOT-X / CELL)
           COMPUTE CELL-ROW = FUNCTION INTEGER(SPOT-Z / CELL)
           MOVE 9 TO NEAREST
           PERFORM VARYING R-STEP FROM -1 BY 1 UNTIL R-STEP > 1
               PERFORM VARYING C-STEP FROM -1 BY 1 UNTIL C-STEP > 1
                   PERFORM LOOK-AT-A-SQUARE
               END-PERFORM
           END-PERFORM
           COMPUTE SHADOW = 1 - 0.85 * FUNCTION EXP(0 - NEAREST * 9)
           COMPUTE SHADOW = FUNCTION MAX(0.05, SHADOW).

       LOOK-AT-A-SQUARE.
           IF CELL-ROW + R-STEP >= 0 AND CELL-ROW + R-STEP < 64
              AND CELL-COL + C-STEP >= 0 AND CELL-COL + C-STEP < 64
               IF FOOT-HEIGHT(CELL-ROW + R-STEP + 1,
                              CELL-COL + C-STEP + 1) > 0
                   COMPUTE GAP-X = FUNCTION ABS(SPOT-X
                         - (CELL-COL + C-STEP + 0.5) * CELL) - 0.4
                   COMPUTE GAP-Z = FUNCTION ABS(SPOT-Z
                         - (CELL-ROW + R-STEP + 0.5) * CELL) - 0.36
                   COMPUTE GAP-X = FUNCTION SQRT(FUNCTION MAX(GAP-X, 0)
                       ** 2 + FUNCTION MAX(GAP-Z, 0) ** 2)
                   COMPUTE NEAREST = FUNCTION MIN(NEAREST, GAP-X)
               END-IF
           END-IF.

       COPY ROOMLIGHT.
