       IDENTIFICATION DIVISION.
       PROGRAM-ID. DUST.
      * A vertex program for the dust in the air: CALLed once for
      * each mote, three thousand of them. A mote is worked out from
      * its number alone, so there is no table of them anywhere. It
      * drifts on the air conditioning's draught, and it shows only
      * where a ceiling fixture that is on lights it from above.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY AIR.
       01 DUSTINESS                COMP-1 VALUE 1.
          88 DUSTINESS-RANGE       VALUE 0 THRU 4.
       LOCAL-STORAGE SECTION.
       01 N                        COMP-1.
       01 U1                       COMP-1.
       01 U2                       COMP-1.
       01 U3                       COMP-1.
       01 HERE-X                   COMP-1.
       01 HERE-Y                   COMP-1.
       01 HERE-Z                   COMP-1.
       01 TUBE-I                   COMP-1.
       01 TUBE-J                   COMP-1.
       01 TUBE-X                   COMP-1.
       01 TUBE-Z                   COMP-1.
       01 TUBE-LUCK                COMP-1.
       01 LIT                      COMP-1.
       01 AWAY                     COMP-1.
       LINKAGE SECTION.
       01 VERTEX.
          05 VERTEX-NO             PIC S9(9) COMP-5.
       COPY GPU.
       COPY HALL.
       01 PLACE.
          05 CLIP-X                COMP-1.
          05 CLIP-Y                COMP-1.
          05 CLIP-Z                COMP-1.
          05 CLIP-W                COMP-1.
       01 POINT-SIZE               COMP-1.
       01 SHOWING.
          05 MOTE-GLOW             COMP-1.
       PROCEDURE DIVISION USING VERTEX PLACE POINT-SIZE SHOWING.
       MAIN-LINE.
      *    Steps of the golden ratio and its cousins: the same mote
      *    gets the same numbers every frame.
           COMPUTE N = VERTEX-NO
           COMPUTE U1 = FUNCTION FRACTION-PART(N * 0.6180339887)
           COMPUTE U2 = FUNCTION FRACTION-PART(N * 0.7548776662)
           COMPUTE U3 = FUNCTION FRACTION-PART(N * 0.5698402910)
           COMPUTE HERE-X = FUNCTION MOD(U1 * HALL-W + CLOCK * 0.03,
                            HALL-W)
           COMPUTE HERE-Z = FUNCTION MOD(U3 * HALL-D + CLOCK * 0.011,
                            HALL-D)
           COMPUTE HERE-Y = 0.3 + U2 * (HALL-H - 0.5)
                 + 0.12 * FUNCTION SIN(CLOCK * 0.21 + U1 * 40)
           PERFORM FIND-ITS-LIGHT
           COMPUTE CLIP-X = VIEW-X(1) * HERE-X + VIEW-X(2) * HERE-Y
                          + VIEW-X(3) * HERE-Z + VIEW-X(4)
           COMPUTE CLIP-Y = VIEW-Y(1) * HERE-X + VIEW-Y(2) * HERE-Y
                          + VIEW-Y(3) * HERE-Z + VIEW-Y(4)
           COMPUTE CLIP-Z = VIEW-Z(1) * HERE-X + VIEW-Z(2) * HERE-Y
                          + VIEW-Z(3) * HERE-Z + VIEW-Z(4)
           COMPUTE CLIP-W = VIEW-W(1) * HERE-X + VIEW-W(2) * HERE-Y
                          + VIEW-W(3) * HERE-Z + VIEW-W(4)
           COMPUTE POINT-SIZE = FUNCTION MAX(1, FUNCTION MIN(6,
                 4 / FUNCTION MAX(CLIP-W, 0.1)))
      *    Close to the eye it would be a blur: let it go.
           COMPUTE MOTE-GLOW = LIT * DUSTINESS * 0.05
                 * FUNCTION MIN(1, FUNCTION MAX(0, CLIP-W - 0.6))
           GOBACK.

      * The fixture above the mote, worked out as ROOMLIGHT does it:
      * if it is on, the mote is lit by a cone under it.
       FIND-ITS-LIGHT.
           COMPUTE TUBE-I = FUNCTION INTEGER(HERE-X / TUBE-PITCH-X)
           COMPUTE TUBE-J = FUNCTION INTEGER(HERE-Z / TUBE-PITCH-Z)
           COMPUTE TUBE-X = (TUBE-I + 0.5) * TUBE-PITCH-X
           COMPUTE TUBE-Z = (TUBE-J + 0.5) * TUBE-PITCH-Z
           MOVE 0 TO LIT
           IF TUBE-X > 0.6 AND TUBE-X < HALL-W - 0.6
               COMPUTE TUBE-LUCK = FUNCTION MOD(TUBE-I * 1103
                              + TUBE-J * 2269 + 37, 4093)
               COMPUTE TUBE-LUCK = FUNCTION MOD(TUBE-LUCK
                   * TUBE-LUCK + TUBE-I * 17, 4093) / 4093
               IF TUBE-LUCK < TUBES-LIT
                   COMPUTE AWAY = (FUNCTION MAX(0, FUNCTION ABS(HERE-X
                       - TUBE-X) - TUBE-LENGTH / 2) ** 2
                       + (HERE-Z - TUBE-Z) ** 2)
                       / (0.15 + (HALL-H - HERE-Y) * 0.25) ** 2
                   COMPUTE LIT = FUNCTION EXP(0 - AWAY) * TUBE-POWER
               END-IF
           END-IF.
