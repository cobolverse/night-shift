      * ROOMLIGHT: the paragraphs every material in the room
      * PERFORMs. cob3d's own lighting, physically based (GGX, Smith
      * and Schlick), with the ceiling added: a grid of fixtures that
      * would be forty lights, and costs four. FUNCTION INTEGER says
      * which four fixtures are nearest, and only those are lit.
      *
      * Before LIGHT-THE-SURFACE: SHADE-NORMAL (of length 1), the
      * SPOT it is at, ALBEDO, METALNESS, ROUGHNESS, OCCLUSION and
      * GLOW. The lamps come from LIGHTS, the room from HALL, and
      * the dials from AIR.
       LIGHT-THE-SURFACE.
           COMPUTE TE-X = EYE-X - SPOT-X
           COMPUTE TE-Y = EYE-Y - SPOT-Y
           COMPUTE TE-Z = EYE-Z - SPOT-Z
           COMPUTE MAG = FUNCTION SQRT(TE-X * TE-X + TE-Y * TE-Y
                                        + TE-Z * TE-Z) + 0.000001
           COMPUTE TE-X = TE-X / MAG
           COMPUTE TE-Y = TE-Y / MAG
           COMPUTE TE-Z = TE-Z / MAG
           COMPUTE N-DOT-V = SN-X * TE-X + SN-Y * TE-Y + SN-Z * TE-Z
           COMPUTE N-DOT-V = FUNCTION MAX(N-DOT-V, 0.0001)
           COMPUTE ROUGHNESS = FUNCTION MAX(ROUGHNESS, 0.045)
           COMPUTE ALPHA-2 = ROUGHNESS ** 4
           COMPUTE K-ROUGH = (ROUGHNESS + 1) ** 2 / 8
           COMPUTE F0-R = 0.04 + (ALBEDO-R - 0.04) * METALNESS
           COMPUTE F0-G = 0.04 + (ALBEDO-G - 0.04) * METALNESS
           COMPUTE F0-B = 0.04 + (ALBEDO-B - 0.04) * METALNESS
      *    The way a mirror would send the eye, for the tubes.
           COMPUTE RF-X = 2 * N-DOT-V * SN-X - TE-X
           COMPUTE RF-Y = 2 * N-DOT-V * SN-Y - TE-Y
           COMPUTE RF-Z = 2 * N-DOT-V * SN-Z - TE-Z
           MOVE 0 TO SUM-R SUM-G SUM-B
           PERFORM SHINE-ONE-LIGHT VARYING LIGHT-NO FROM 1 BY 1
                   UNTIL LIGHT-NO > LIGHTS-ON
           COMPUTE NEAR-I = FUNCTION INTEGER(SPOT-X / TUBE-PITCH-X
                                             - 0.5)
           COMPUTE NEAR-J = FUNCTION INTEGER(SPOT-Z / TUBE-PITCH-Z
                                             - 0.5)
      *    How far the spot is from the first of the four, as parts
      *    of a pitch. A fixture fades out as the spot leaves it, so
      *    where one four gives way to the next there is no seam.
           COMPUTE PART-I = SPOT-X / TUBE-PITCH-X - 0.5 - NEAR-I
           COMPUTE PART-J = SPOT-Z / TUBE-PITCH-Z - 0.5 - NEAR-J
           PERFORM VARYING STEP-I FROM 0 BY 1 UNTIL STEP-I > 1
               PERFORM VARYING STEP-J FROM 0 BY 1 UNTIL STEP-J > 1
                   COMPUTE TUBE-I = NEAR-I + STEP-I
                   COMPUTE TUBE-J = NEAR-J + STEP-J
                   COMPUTE TUBE-WEIGHT = FUNCTION MIN(1, 2 * FUNCTION
                       ABS(1 - STEP-I - PART-I)) * FUNCTION MIN(1, 2
                       * FUNCTION ABS(1 - STEP-J - PART-J))
                   PERFORM FIND-THE-TUBE
                   IF TUBE-ON > 0
                       PERFORM SHINE-ONE-TUBE
                   END-IF
               END-PERFORM
           END-PERFORM
           PERFORM BOUNCE-ALL-AROUND
           COMPUTE SHADE-R = (SUM-R + GLOW-R) * EXPOSURE
           COMPUTE SHADE-G = (SUM-G + GLOW-G) * EXPOSURE
           COMPUTE SHADE-B = (SUM-B + GLOW-B) * EXPOSURE
           PERFORM DEVELOP-THE-FILM.

      * Where fixture TUBE-I, TUBE-J hangs, and whether it is on. A
      * fixture's luck is FUNCTION MOD of where it is, worked in whole
      * numbers, so a GPU and a CPU agree; a few of the ones
      * that are on are old, and flicker.
       FIND-THE-TUBE.
           COMPUTE TUBE-X = (TUBE-I + 0.5) * TUBE-PITCH-X
           COMPUTE TUBE-Z = (TUBE-J + 0.5) * TUBE-PITCH-Z
           COMPUTE TUBE-Y = HALL-H - 0.06
           MOVE 0 TO TUBE-ON
           IF TUBE-X > 0.6 AND TUBE-X < HALL-W - 0.6
              AND TUBE-Z > 0 AND TUBE-Z < HALL-D
               COMPUTE TUBE-LUCK = FUNCTION MOD(TUBE-I * 1103
                              + TUBE-J * 2269 + 37, 4093)
               COMPUTE TUBE-LUCK = FUNCTION MOD(TUBE-LUCK * TUBE-LUCK
                              + TUBE-I * 17, 4093) / 4093
               IF TUBE-LUCK < TUBES-LIT
                   MOVE 1 TO TUBE-ON
                   IF TUBE-LUCK > TUBES-LIT - 0.06
                       COMPUTE TUBE-ON = FUNCTION MAX(0,
                           FUNCTION SIN(CLOCK * 31 + TUBE-LUCK * 90)
                         + FUNCTION SIN(CLOCK * 2.3) * 1.6 + 0.6)
                       COMPUTE TUBE-ON = FUNCTION MIN(1, TUBE-ON)
                   END-IF
               END-IF
           END-IF.

      * A tube is a line of light. The point on it nearest the way
      * a mirror would look stands in for all of it.
       SHINE-ONE-TUBE.
           COMPUTE EA-X = TUBE-X - TUBE-LENGTH / 2 - SPOT-X
           COMPUTE EA-Y = TUBE-Y - SPOT-Y
           COMPUTE EA-Z = TUBE-Z - SPOT-Z
           MOVE TUBE-LENGTH TO SP-X
           MOVE 0 TO SP-Y SP-Z
           COMPUTE R-DOT-A = RF-X * EA-X + RF-Y * EA-Y + RF-Z * EA-Z
           COMPUTE R-DOT-S = RF-X * SP-X
           COMPUTE A-DOT-S = EA-X * SP-X
           COMPUTE S-DOT-S = SP-X * SP-X
           COMPUTE ALONG-T = (R-DOT-A * R-DOT-S - A-DOT-S)
                           / (S-DOT-S - R-DOT-S * R-DOT-S + 0.0001)
           COMPUTE ALONG-T = FUNCTION MAX(0, FUNCTION MIN(1, ALONG-T))
      *    Seen end on, the mirror's way runs along the tube and the
      *    nearest point on it is anywhere: lean on the point nearest
      *    the spot instead, so a wall shows no ring.
           COMPUTE NEAREST-T = FUNCTION MAX(0, FUNCTION MIN(1,
                               0 - A-DOT-S / S-DOT-S))
           COMPUTE ALONG-WEIGHT = (1 - RF-X * RF-X) ** 2
           COMPUTE ALONG-T = NEAREST-T
                           + (ALONG-T - NEAREST-T) * ALONG-WEIGHT
           COMPUTE TL-X = EA-X + SP-X * ALONG-T
           COMPUTE TL-Y = EA-Y
           COMPUTE TL-Z = EA-Z
           COMPUTE DISTANCE-TO = FUNCTION SQRT(TL-X * TL-X
                                 + TL-Y * TL-Y + TL-Z * TL-Z) + 0.0001
           COMPUTE TL-X = TL-X / DISTANCE-TO
           COMPUTE TL-Y = TL-Y / DISTANCE-TO
           COMPUTE TL-Z = TL-Z / DISTANCE-TO
      *    A fixture shines down, not sideways.
           COMPUTE FALLOFF = TUBE-POWER * TUBE-ON * TUBE-WEIGHT
                 * FUNCTION MAX(0, TL-Y) ** 0.5
                 / (DISTANCE-TO * DISTANCE-TO + 0.3)
           COMPUTE IN-R = TUBE-WARM-R * FALLOFF
           COMPUTE IN-G = TUBE-WARM-G * FALLOFF
           COMPUTE IN-B = TUBE-WARM-B * FALLOFF
           PERFORM ADD-THE-LIGHT.

      * One of the lamps that SCENE keeps: how much reaches the spot.
       SHINE-ONE-LIGHT.
           IF PLACE-KIND(LIGHT-NO) = 1
               MOVE PLACE-X(LIGHT-NO) TO TL-X
               MOVE PLACE-Y(LIGHT-NO) TO TL-Y
               MOVE PLACE-Z(LIGHT-NO) TO TL-Z
               MOVE 1 TO FALLOFF
           ELSE
               COMPUTE TL-X = PLACE-X(LIGHT-NO) - SPOT-X
               COMPUTE TL-Y = PLACE-Y(LIGHT-NO) - SPOT-Y
               COMPUTE TL-Z = PLACE-Z(LIGHT-NO) - SPOT-Z
               COMPUTE DISTANCE-TO = FUNCTION SQRT(TL-X * TL-X
                                 + TL-Y * TL-Y + TL-Z * TL-Z) + 0.0001
               COMPUTE TL-X = TL-X / DISTANCE-TO
               COMPUTE TL-Y = TL-Y / DISTANCE-TO
               COMPUTE TL-Z = TL-Z / DISTANCE-TO
               COMPUTE EDGE-FADE = 1 - (DISTANCE-TO
                                        / COLOR-REACH(LIGHT-NO)) ** 4
               COMPUTE EDGE-FADE = FUNCTION MAX(EDGE-FADE, 0) ** 2
               COMPUTE FALLOFF = EDGE-FADE / (DISTANCE-TO ** 2 + 1)
           END-IF
           COMPUTE IN-R = COLOR-R(LIGHT-NO) * FALLOFF
           COMPUTE IN-G = COLOR-G(LIGHT-NO) * FALLOFF
           COMPUTE IN-B = COLOR-B(LIGHT-NO) * FALLOFF
           PERFORM ADD-THE-LIGHT.

      * Light IN coming along TO-LIGHT: how much of it the surface
      * sends to the eye.
       ADD-THE-LIGHT.
           COMPUTE N-DOT-L = SN-X * TL-X + SN-Y * TL-Y + SN-Z * TL-Z
           IF N-DOT-L > 0 AND FALLOFF > 0
               COMPUTE HW-X = TL-X + TE-X
               COMPUTE HW-Y = TL-Y + TE-Y
               COMPUTE HW-Z = TL-Z + TE-Z
               COMPUTE MAG = FUNCTION SQRT(HW-X * HW-X + HW-Y * HW-Y
                                            + HW-Z * HW-Z) + 0.000001
               COMPUTE N-DOT-H = (SN-X * HW-X + SN-Y * HW-Y
                                  + SN-Z * HW-Z) / MAG
               COMPUTE N-DOT-H = FUNCTION MAX(N-DOT-H, 0)
               COMPUTE V-DOT-H = (TE-X * HW-X + TE-Y * HW-Y
                                  + TE-Z * HW-Z) / MAG
               COMPUTE V-DOT-H = FUNCTION MAX(V-DOT-H, 0)
               COMPUTE SPREAD = ALPHA-2 / (FUNCTION PI
                     * (N-DOT-H * N-DOT-H * (ALPHA-2 - 1) + 1) ** 2)
               COMPUTE HIDING = N-DOT-V
                     / (N-DOT-V * (1 - K-ROUGH) + K-ROUGH)
                     * N-DOT-L / (N-DOT-L * (1 - K-ROUGH) + K-ROUGH)
               COMPUTE SPECULAR = SPREAD * HIDING
                                / (4 * N-DOT-V * N-DOT-L + 0.0001)
               COMPUTE MIX-T = (1 - V-DOT-H) ** 5
               COMPUTE FR-R = F0-R + (1 - F0-R) * MIX-T
               COMPUTE FR-G = F0-G + (1 - F0-G) * MIX-T
               COMPUTE FR-B = F0-B + (1 - F0-B) * MIX-T
               COMPUTE SUM-R = SUM-R + IN-R * N-DOT-L
                     * (FR-R * SPECULAR + (1 - FR-R)
                     * (1 - METALNESS) * ALBEDO-R / FUNCTION PI)
               COMPUTE SUM-G = SUM-G + IN-G * N-DOT-L
                     * (FR-G * SPECULAR + (1 - FR-G)
                     * (1 - METALNESS) * ALBEDO-G / FUNCTION PI)
               COMPUTE SUM-B = SUM-B + IN-B * N-DOT-L
                     * (FR-B * SPECULAR + (1 - FR-B)
                     * (1 - METALNESS) * ALBEDO-B / FUNCTION PI)
           END-IF.

      * Light that has bounced round the room lights everything a
      * little, more from above than below.
       BOUNCE-ALL-AROUND.
           COMPUTE MIX-T = 0.5 + 0.5 * SN-Y
           COMPUTE HEMI-R = GROUND-R + (SKY-R - GROUND-R) * MIX-T
           COMPUTE HEMI-G = GROUND-G + (SKY-G - GROUND-G) * MIX-T
           COMPUTE HEMI-B = GROUND-B + (SKY-B - GROUND-B) * MIX-T
           COMPUTE SUM-R = SUM-R + HEMI-R * OCCLUSION * ALBEDO-R
                         * (1 - METALNESS)
           COMPUTE SUM-G = SUM-G + HEMI-G * OCCLUSION * ALBEDO-G
                         * (1 - METALNESS)
           COMPUTE SUM-B = SUM-B + HEMI-B * OCCLUSION * ALBEDO-B
                         * (1 - METALNESS)
           COMPUTE MIX-T = FUNCTION MAX(0, FUNCTION MIN(1,
                           0.5 + 0.5 * RF-Y))
           COMPUTE HEMI-R = GROUND-R + (SKY-R - GROUND-R) * MIX-T
           COMPUTE HEMI-G = GROUND-G + (SKY-G - GROUND-G) * MIX-T
           COMPUTE HEMI-B = GROUND-B + (SKY-B - GROUND-B) * MIX-T
           COMPUTE MAG = (1 - N-DOT-V) ** 5 * (1 - ROUGHNESS)
           COMPUTE SUM-R = SUM-R + HEMI-R * OCCLUSION
                 * (F0-R + (1 - F0-R) * MAG) * (1 - ROUGHNESS * 0.7)
           COMPUTE SUM-G = SUM-G + HEMI-G * OCCLUSION
                 * (F0-G + (1 - F0-G) * MAG) * (1 - ROUGHNESS * 0.7)
           COMPUTE SUM-B = SUM-B + HEMI-B * OCCLUSION
                 * (F0-B + (1 - F0-B) * MAG) * (1 - ROUGHNESS * 0.7).

      * Film: bright light rolls off instead of clipping (ACES, as
      * Krzysztof Narkowicz fitted it). It is left linear, and above
      * one where it is bright, for the glow; FINISH encodes it.
       DEVELOP-THE-FILM.
           COMPUTE SHADE-R = FUNCTION MAX(SHADE-R, 0)
           COMPUTE SHADE-G = FUNCTION MAX(SHADE-G, 0)
           COMPUTE SHADE-B = FUNCTION MAX(SHADE-B, 0).
