       IDENTIFICATION DIVISION.
       PROGRAM-ID. MOTE.
      * Draws one mote of DUST: a soft round speck of warm light.
      * POINT-AT is where this pixel is in the speck.
       DATA DIVISION.
       LOCAL-STORAGE SECTION.
       01 DX                       COMP-1.
       01 DY                       COMP-1.
       01 SOFT                     COMP-1.
       LINKAGE SECTION.
       01 SHOWING.
          05 MOTE-GLOW             COMP-1.
       01 POINT-AT.
          05 POINT-X               COMP-1.
          05 POINT-Y               COMP-1.
       01 COLOR-OUT.
          05 OUT-R                 COMP-1.
          05 OUT-G                 COMP-1.
          05 OUT-B                 COMP-1.
          05 OUT-A                 COMP-1.
       PROCEDURE DIVISION USING SHOWING POINT-AT COLOR-OUT.
       MAIN-LINE.
           COMPUTE DX = POINT-X * 2 - 1
           COMPUTE DY = POINT-Y * 2 - 1
           COMPUTE SOFT = FUNCTION EXP(0 - (DX * DX + DY * DY) * 4)
           MOVE 1 TO OUT-R
           MOVE 0.93 TO OUT-G
           MOVE 0.82 TO OUT-B
           COMPUTE OUT-A = SOFT * MOTE-GLOW
           GOBACK.
