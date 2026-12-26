       IDENTIFICATION DIVISION.
       PROGRAM-ID. NIGHTLY.
      * The nightly posting run of the Night Shift Savings and Loan.
      * The page CALLs it once for every card on tonight's tape, as
      * a READ would hand it the next record. It posts the card to
      * the account, prints a line on the printer, and tells the
      * operator's console anything worth knowing.
      *
      * This is the program the machine room is running. Change it,
      * and the printer, the console and the lamps change with it.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78 ACCOUNTS-KEPT            VALUE 24.
      * Monthly interest, and what an overdraft costs.
       78 INTEREST-RATE            VALUE 0.0125.
       78 OVERDRAFT-FEE            VALUE 15.00.
       01 LEDGER.
          05 ACCOUNT OCCURS 24 TIMES.
             10 BALANCE            PIC S9(7)V99 COMP-3.
             10 POSTINGS           PIC S9(4) COMP-5.
       01 TONIGHT.
          05 NIGHT-NO              PIC 9(4) VALUE 0.
          05 CARDS-READ            PIC 9(4) VALUE 0.
          05 LINES-ON-PAGE         PIC S9(4) COMP-5 VALUE 0.
          05 PAGE-NO               PIC 9(4) VALUE 0.
          05 DEPOSITS              PIC S9(7)V99 COMP-3 VALUE 0.
          05 WITHDRAWALS           PIC S9(7)V99 COMP-3 VALUE 0.
          05 INTEREST-PAID         PIC S9(7)V99 COMP-3 VALUE 0.
          05 FEES-TAKEN            PIC S9(7)V99 COMP-3 VALUE 0.
          05 OVERDRAWN-COUNT       PIC 9(4) VALUE 0.
       01 A-NO                     PIC S9(4) COMP-5.
       01 AMOUNT                   PIC S9(7)V99 COMP-3.
       01 INTEREST                 PIC S9(7)V99 COMP-3.
      * EDIT-MONEY turns EDIT-IN into Z,ZZZ,ZZ9.99- in EDIT-OUT.
       01 EDIT-IN                  PIC S9(7)V99 COMP-3.
       01 EDIT-ABS                 PIC S9(7)V99 COMP-3.
       01 EDIT-DIGITS.
          05 ED-WHOLE              PIC 9(7).
          05 ED-CENTS              PIC 99.
       01 EDIT-TEXT REDEFINES EDIT-DIGITS PIC X(9).
       01 EDIT-OUT                 PIC X(13).
       01 E-IN                     PIC S9(4) COMP-5.
       01 E-OUT                    PIC S9(4) COMP-5.
       01 E-SEEN                   PIC 9.
       01 HEADING-1.
          05 FILLER                PIC X(30) VALUE
             "NIGHT SHIFT SAVINGS AND LOAN".
          05 FILLER                PIC X(22) VALUE
             "NIGHTLY POSTING RUN".
          05 FILLER                PIC X(6) VALUE "NIGHT ".
          05 H1-NIGHT              PIC 9(4).
          05 FILLER                PIC X(7) VALUE "  PAGE ".
          05 H1-PAGE               PIC 9(4).
       01 HEADING-2.
          05 FILLER                PIC X(42) VALUE
             "ACCT  NAME                 POSTING".
          05 FILLER                PIC X(38) VALUE
             "       AMOUNT         BALANCE".
       01 COUNT-TEXT.
          05 FILLER                PIC X(5) VALUE "RECS ".
          05 CT-READ               PIC 9(4).
          05 FILLER                PIC X(8) VALUE "  NIGHT ".
          05 CT-NIGHT              PIC 9(4).
       LINKAGE SECTION.
      * The card the tape has just read: 80 columns.
       01 CARD.
          05 CARD-ACCOUNT          PIC 9(4).
          05 CARD-KIND             PIC X.
             88 CARD-STARTS-NIGHT  VALUE "H".
             88 CARD-DEPOSIT       VALUE "D".
             88 CARD-WITHDRAWAL    VALUE "W".
             88 CARD-INTEREST      VALUE "I".
             88 CARD-ENDS-NIGHT    VALUE "T".
          05 CARD-AMOUNT           PIC 9(5)V99.
          05 CARD-NAME             PIC X(20).
          05 FILLER                PIC X(48).
      * What the program hands back: a line for the printer and one
      * for the console, each with a flag that says it was written.
       01 OUTPUT-AREA.
          05 PRINTED               PIC 9.
          05 PRINT-LINE            PIC X(80).
          05 SECOND-LINE           PIC X(80).
          05 TOLD                  PIC 9.
          05 CONSOLE-LINE          PIC X(40).
          05 RETURN-CODE-OUT       PIC 9(4).
       PROCEDURE DIVISION USING CARD OUTPUT-AREA.
       MAIN-LINE.
           MOVE 0 TO PRINTED TOLD
           MOVE SPACES TO PRINT-LINE SECOND-LINE CONSOLE-LINE
           ADD 1 TO CARDS-READ
           EVALUATE TRUE
               WHEN CARD-STARTS-NIGHT PERFORM START-THE-NIGHT
               WHEN CARD-ENDS-NIGHT   PERFORM END-THE-NIGHT
               WHEN OTHER             PERFORM POST-THE-CARD
           END-EVALUATE
           GOBACK.

      * The first card of the night: open the ledger, the first time
      * with an opening balance for everybody, and head a new page.
       START-THE-NIGHT.
           ADD 1 TO NIGHT-NO
           MOVE 1 TO CARDS-READ
           INITIALIZE DEPOSITS WITHDRAWALS INTEREST-PAID FEES-TAKEN
                      OVERDRAWN-COUNT
           IF NIGHT-NO = 1
               PERFORM VARYING A-NO FROM 1 BY 1
                       UNTIL A-NO > ACCOUNTS-KEPT
                   COMPUTE BALANCE(A-NO) = A-NO * 731.17 + 250
                   MOVE 0 TO POSTINGS(A-NO)
               END-PERFORM
           END-IF
           MOVE NIGHT-NO TO CT-NIGHT
           MOVE "NS001I NIGHTLY STARTED, NIGHT" TO CONSOLE-LINE
           MOVE NIGHT-NO TO CONSOLE-LINE(31:4)
           MOVE 1 TO TOLD
           MOVE 0 TO RETURN-CODE-OUT
           PERFORM NEW-PAGE.

       NEW-PAGE.
           ADD 1 TO PAGE-NO
           MOVE NIGHT-NO TO H1-NIGHT
           MOVE PAGE-NO TO H1-PAGE
           MOVE HEADING-1 TO PRINT-LINE
           MOVE HEADING-2 TO SECOND-LINE
           MOVE 1 TO PRINTED
           MOVE 2 TO LINES-ON-PAGE.

      * A deposit, a withdrawal or interest, posted to its account.
       POST-THE-CARD.
           MOVE CARD-ACCOUNT TO A-NO
           IF A-NO < 1 OR A-NO > ACCOUNTS-KEPT
               MOVE "NS102E NO SUCH ACCOUNT" TO CONSOLE-LINE
               MOVE CARD-ACCOUNT TO CONSOLE-LINE(24:4)
               MOVE 1 TO TOLD
               MOVE 8 TO RETURN-CODE-OUT
           ELSE
               MOVE CARD-AMOUNT TO AMOUNT
               EVALUATE TRUE
                   WHEN CARD-DEPOSIT
                       ADD AMOUNT TO BALANCE(A-NO) DEPOSITS
                       MOVE "DEPOSIT" TO PRINT-LINE(28:10)
                   WHEN CARD-WITHDRAWAL
                       SUBTRACT AMOUNT FROM BALANCE(A-NO)
                       ADD AMOUNT TO WITHDRAWALS
                       MOVE "WITHDRAWAL" TO PRINT-LINE(28:10)
                   WHEN CARD-INTEREST
                       PERFORM PAY-INTEREST
                   WHEN OTHER
                       MOVE "NS103W CARD KIND ? SKIPPED" TO
                            CONSOLE-LINE
                       MOVE CARD-KIND TO CONSOLE-LINE(18:1)
                       MOVE 1 TO TOLD
               END-EVALUATE
               ADD 1 TO POSTINGS(A-NO)
               PERFORM PRINT-THE-POSTING
               IF BALANCE(A-NO) < 0 AND CARD-WITHDRAWAL
                   PERFORM CHARGE-THE-OVERDRAFT
               END-IF
           END-IF.

      * Interest on what is in the account, to the nearest cent.
       PAY-INTEREST.
           IF BALANCE(A-NO) > 0
               COMPUTE INTEREST ROUNDED =
                       BALANCE(A-NO) * INTEREST-RATE
           ELSE
               MOVE 0 TO INTEREST
           END-IF
           MOVE INTEREST TO AMOUNT
           ADD INTEREST TO BALANCE(A-NO) INTEREST-PAID
           MOVE "INTEREST" TO PRINT-LINE(28:10).

       CHARGE-THE-OVERDRAFT.
           SUBTRACT OVERDRAFT-FEE FROM BALANCE(A-NO)
           ADD OVERDRAFT-FEE TO FEES-TAKEN
           ADD 1 TO OVERDRAWN-COUNT
           MOVE "NS201W ACCOUNT      OVERDRAWN" TO CONSOLE-LINE
           MOVE CARD-ACCOUNT TO CONSOLE-LINE(16:4)
           MOVE 1 TO TOLD
           MOVE 4 TO RETURN-CODE-OUT
           MOVE "OVERDRAFT FEE" TO SECOND-LINE(28:13)
           MOVE OVERDRAFT-FEE TO EDIT-IN
           PERFORM EDIT-MONEY
           MOVE EDIT-OUT TO SECOND-LINE(43:13)
           MOVE BALANCE(A-NO) TO EDIT-IN
           PERFORM EDIT-MONEY
           MOVE EDIT-OUT TO SECOND-LINE(58:13)
           MOVE "*" TO SECOND-LINE(72:1).

       PRINT-THE-POSTING.
           MOVE CARD-ACCOUNT TO PRINT-LINE(1:4)
           MOVE CARD-NAME TO PRINT-LINE(7:20)
           MOVE AMOUNT TO EDIT-IN
           PERFORM EDIT-MONEY
           MOVE EDIT-OUT TO PRINT-LINE(43:13)
           MOVE BALANCE(A-NO) TO EDIT-IN
           PERFORM EDIT-MONEY
           MOVE EDIT-OUT TO PRINT-LINE(58:13)
           MOVE 1 TO PRINTED
           ADD 1 TO LINES-ON-PAGE.

      * The last card: the totals, and how the run ended.
       END-THE-NIGHT.
           MOVE "TOTALS   DEPOSITS" TO PRINT-LINE(7:20)
           MOVE DEPOSITS TO EDIT-IN
           PERFORM EDIT-MONEY
           MOVE EDIT-OUT TO PRINT-LINE(43:13)
           MOVE "WITHDRAWN" TO PRINT-LINE(28:10)
           MOVE WITHDRAWALS TO EDIT-IN
           PERFORM EDIT-MONEY
           MOVE EDIT-OUT TO PRINT-LINE(58:13)
           MOVE "INTEREST PAID" TO SECOND-LINE(7:20)
           MOVE INTEREST-PAID TO EDIT-IN
           PERFORM EDIT-MONEY
           MOVE EDIT-OUT TO SECOND-LINE(43:13)
           MOVE "FEES" TO SECOND-LINE(28:10)
           MOVE FEES-TAKEN TO EDIT-IN
           PERFORM EDIT-MONEY
           MOVE EDIT-OUT TO SECOND-LINE(58:13)
           MOVE 1 TO PRINTED
           MOVE CARDS-READ TO CT-READ
           MOVE "NS999I NIGHTLY ENDED  RC=" TO CONSOLE-LINE
           MOVE RETURN-CODE-OUT TO CONSOLE-LINE(26:4)
           MOVE 1 TO TOLD.

      * Money as a person reads it: Z,ZZZ,ZZ9.99- written out by
      * hand, a digit at a time, with the leading zeros left off.
       EDIT-MONEY.
           COMPUTE EDIT-ABS = FUNCTION ABS(EDIT-IN)
           MOVE EDIT-ABS TO ED-WHOLE
           COMPUTE ED-CENTS = (EDIT-ABS - ED-WHOLE) * 100
           MOVE SPACES TO EDIT-OUT
           MOVE 0 TO E-SEEN
           MOVE 1 TO E-OUT
           PERFORM VARYING E-IN FROM 1 BY 1 UNTIL E-IN > 7
               IF EDIT-TEXT(E-IN:1) NOT = "0" OR E-IN = 7
                   MOVE 1 TO E-SEEN
               END-IF
               IF E-SEEN = 1
                   MOVE EDIT-TEXT(E-IN:1) TO EDIT-OUT(E-OUT:1)
               END-IF
               ADD 1 TO E-OUT
               IF E-IN = 1 OR E-IN = 4
                   IF E-SEEN = 1
                       MOVE "," TO EDIT-OUT(E-OUT:1)
                   END-IF
                   ADD 1 TO E-OUT
               END-IF
           END-PERFORM
           MOVE "." TO EDIT-OUT(10:1)
           MOVE EDIT-TEXT(8:2) TO EDIT-OUT(11:2)
           IF EDIT-IN < 0
               MOVE "-" TO EDIT-OUT(13:1)
           END-IF.
