       IDENTIFICATION DIVISION.
       PROGRAM-ID. MESH.
      * The vertex program for every model. The GPU CALLs it three
      * times for each triangle. It looks the triangle up, then the
      * corner, then the node the corner belongs to, and puts the
      * corner in the world and then on the screen.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY RANGE.
       LOCAL-STORAGE SECTION.
       01 TRIANGLE-NO              PIC S9(9) COMP-5.
       01 CORNER-NO                PIC S9(9) COMP-5.
       01 ROW-NO                   PIC S9(9) COMP-5.
       01 COLUMN-NO                PIC S9(9) COMP-5.
       01 NODE-NO                  PIC S9(9) COMP-5.
       01 FROM-X                   COMP-1.
       01 FROM-Y                   COMP-1.
       01 FROM-Z                   COMP-1.
       LINKAGE SECTION.
       01 VERTEX.
          05 VERTEX-NO             PIC S9(9) COMP-5.
       COPY MESH.
       COPY GPU.
       01 PLACE.
          05 CLIP-X                COMP-1.
          05 CLIP-Y                COMP-1.
          05 CLIP-Z                COMP-1.
          05 CLIP-W                COMP-1.
       COPY SURFACE.
       PROCEDURE DIVISION USING VERTEX PLACE SPOT FACING GRAIN
                                TEXTURE-AT.
       FIND-THE-CORNER.
           COMPUTE TRIANGLE-NO = FIRST-TRIANGLE + VERTEX-NO / 3
           COMPUTE ROW-NO = TRIANGLE-NO / 1024 + 1
           COMPUTE COLUMN-NO = FUNCTION MOD(TRIANGLE-NO, 1024) + 1
           EVALUATE FUNCTION MOD(VERTEX-NO, 3)
               WHEN 0 MOVE CORNER-A(ROW-NO, COLUMN-NO) TO CORNER-NO
               WHEN 1 MOVE CORNER-B(ROW-NO, COLUMN-NO) TO CORNER-NO
               WHEN OTHER
                   MOVE CORNER-C(ROW-NO, COLUMN-NO) TO CORNER-NO
           END-EVALUATE
           COMPUTE ROW-NO = CORNER-NO / 1024 + 1
           COMPUTE COLUMN-NO = FUNCTION MOD(CORNER-NO, 1024) + 1
           COMPUTE NODE-NO = POS-NODE(ROW-NO, COLUMN-NO) + 0.5
           PERFORM INTO-THE-WORLD
           PERFORM ONTO-THE-SCREEN
           GOBACK.

      * The node's matrix moves the corner; its normal matrix turns
      * the way it faces; the matrix turns the grain too.
       INTO-THE-WORLD.
           MOVE POS-X(ROW-NO, COLUMN-NO) TO FROM-X
           MOVE POS-Y(ROW-NO, COLUMN-NO) TO FROM-Y
           MOVE POS-Z(ROW-NO, COLUMN-NO) TO FROM-Z
           COMPUTE SPOT-X = WORLD-X(NODE-NO, 1) * FROM-X
                          + WORLD-X(NODE-NO, 2) * FROM-Y
                          + WORLD-X(NODE-NO, 3) * FROM-Z
                          + WORLD-X(NODE-NO, 4)
           COMPUTE SPOT-Y = WORLD-Y(NODE-NO, 1) * FROM-X
                          + WORLD-Y(NODE-NO, 2) * FROM-Y
                          + WORLD-Y(NODE-NO, 3) * FROM-Z
                          + WORLD-Y(NODE-NO, 4)
           COMPUTE SPOT-Z = WORLD-Z(NODE-NO, 1) * FROM-X
                          + WORLD-Z(NODE-NO, 2) * FROM-Y
                          + WORLD-Z(NODE-NO, 3) * FROM-Z
                          + WORLD-Z(NODE-NO, 4)
           MOVE NRM-X(ROW-NO, COLUMN-NO) TO FROM-X
           MOVE NRM-Y(ROW-NO, COLUMN-NO) TO FROM-Y
           MOVE NRM-Z(ROW-NO, COLUMN-NO) TO FROM-Z
           COMPUTE FACING-X = NORMALS-X(NODE-NO, 1) * FROM-X
                            + NORMALS-X(NODE-NO, 2) * FROM-Y
                            + NORMALS-X(NODE-NO, 3) * FROM-Z
           COMPUTE FACING-Y = NORMALS-Y(NODE-NO, 1) * FROM-X
                            + NORMALS-Y(NODE-NO, 2) * FROM-Y
                            + NORMALS-Y(NODE-NO, 3) * FROM-Z
           COMPUTE FACING-Z = NORMALS-Z(NODE-NO, 1) * FROM-X
                            + NORMALS-Z(NODE-NO, 2) * FROM-Y
                            + NORMALS-Z(NODE-NO, 3) * FROM-Z
           MOVE TAN-X(ROW-NO, COLUMN-NO) TO FROM-X
           MOVE TAN-Y(ROW-NO, COLUMN-NO) TO FROM-Y
           MOVE TAN-Z(ROW-NO, COLUMN-NO) TO FROM-Z
           COMPUTE GRAIN-X = WORLD-X(NODE-NO, 1) * FROM-X
                           + WORLD-X(NODE-NO, 2) * FROM-Y
                           + WORLD-X(NODE-NO, 3) * FROM-Z
           COMPUTE GRAIN-Y = WORLD-Y(NODE-NO, 1) * FROM-X
                           + WORLD-Y(NODE-NO, 2) * FROM-Y
                           + WORLD-Y(NODE-NO, 3) * FROM-Z
           COMPUTE GRAIN-Z = WORLD-Z(NODE-NO, 1) * FROM-X
                           + WORLD-Z(NODE-NO, 2) * FROM-Y
                           + WORLD-Z(NODE-NO, 3) * FROM-Z
           MOVE TAN-W(ROW-NO, COLUMN-NO) TO GRAIN-W
           MOVE UV-U(ROW-NO, COLUMN-NO) TO TEX-U
           MOVE UV-V(ROW-NO, COLUMN-NO) TO TEX-V.

      * The camera and its lens, in one matrix, put it on screen.
       ONTO-THE-SCREEN.
           COMPUTE CLIP-X = VIEW-X(1) * SPOT-X + VIEW-X(2) * SPOT-Y
                          + VIEW-X(3) * SPOT-Z + VIEW-X(4)
           COMPUTE CLIP-Y = VIEW-Y(1) * SPOT-X + VIEW-Y(2) * SPOT-Y
                          + VIEW-Y(3) * SPOT-Z + VIEW-Y(4)
           COMPUTE CLIP-Z = VIEW-Z(1) * SPOT-X + VIEW-Z(2) * SPOT-Y
                          + VIEW-Z(3) * SPOT-Z + VIEW-Z(4)
           COMPUTE CLIP-W = VIEW-W(1) * SPOT-X + VIEW-W(2) * SPOT-Y
                          + VIEW-W(3) * SPOT-Z + VIEW-W(4).
