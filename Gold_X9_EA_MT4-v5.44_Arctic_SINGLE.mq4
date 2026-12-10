// GOLD X9 EA v5.44 ARCTIC/PREMIUM - BUILD r12 SINGLE-FILE (2026-12-10) - OBJ_BUTTON hotspots, panels not draggable, chart zoom restored
//+------------------------------------------------------------------+
//|                        Gold_X9_EA_MT4-v5.44_Arctic.mq4           |
//|                                    Copyright 2026, Gold X9 System |
//|                   Gold Multi-Strategy Breakout EA - ARCTIC UI     |
//+------------------------------------------------------------------+
#property copyright "Copyright 2026, Gold X9 System"
#property link      "https://example.com"
#property version   "5.44"
#property strict
#property description "Gold X9 Multi-Strategy Breakout EA for MetaTrader 4"
#property description "BUILD 5.44 - ARCTIC MINIMAL dashboard (Model #10), STOP TRADING switch, MAGIC 909090"

//--- Enums
enum ENUM_LOT_SIZING
  {
   LOT_FIXED         = 1, // Fixed Lots
   LOT_TIERED        = 2, // Tiered Lot Sizing (1-100)
   LOT_RISK_FACTOR   = 3, // Risk Scale Factor (Legacy %)
   LOT_TRUE_RISK_PCT = 4, // True % Risk by SL Distance
   LOT_COMPOUND      = 5  // Compound Ladder (each account doubling = +1 step)
  };

enum ENUM_TRADE_FREQ
  {
   FREQ_EXTREMELY_LOW = 1, // Strategies 1-3 (D1)
   FREQ_LOW           = 2, // Strategies 1-5 (D1 + H4 + H1)
   FREQ_MODERATE      = 3, // Strategies 1-7 (D1 + H4 + H1)
   FREQ_HIGH          = 4, // Strategies 1-8 (D1 + H4 + H1)
   FREQ_VERY_HIGH     = 5, // All 9 Strategies (D1 + H4 + H1 + M15)
   FREQ_MANUAL        = 6  // Manual Selection Below
  };

//--- Sub-Strategy Configuration Struct
struct SubStrategyConfig
  {
   int               id;
   string            name;
   string            short_name;
   ENUM_TIMEFRAMES   tf;
   int               fractal_left;
   int               fractal_right;
   double            buy_offset_pct;
   double            sell_offset_pct;
   double            stop_loss_pct;
   double            take_profit_pct;
   double            breakeven_trigger_pct;
   double            breakeven_lock_pct;
   double            trailing_trigger_pct;
   double            trailing_dist_pct;
   double            max_trailing_pct;
   double            salvage_trigger_pct;
   double            salvage_target_pct;
   double            risk_weight;
   bool              active;
  };

//--- Per-Strategy Runtime Cache
struct StrategyRuntime
  {
   datetime          last_bar_time;
   double            cached_swing_high;
   double            cached_swing_low;
   bool              cached_valid;
   datetime          last_close_time;
  };

//--- In-Panel Equity Curve Sample Struct
struct EquityPoint
  {
   datetime          time;
   double            balance;
   double            equity;
   double            hwm;
  };

//--- Profit Analyser Tracker Daily Row Struct
struct DailyProfitRow
  {
   int               day_id;       // YYYYMMDD
   double            lots;         // Total closed lots
   double            profit;       // Net realized P/L (profit + swap + comm)
   double            gain_pct;     // Daily % gain vs day start balance
   double            start_balance;// Balance at the start of the day
   int               trades;       // Closed trades in the day (wins + losses + flat)
   int               wins;         // Winning closed trades
   int               losses;       // Losing closed trades
   double            win_rate;     // Daily win rate %
  };

//--- Profit Analyser period aggregates (TODAY / WEEK / MONTH / TOTAL)
struct PeriodStat
  {
   int               trades;
   int               wins;
   int               losses;
   int               longs;
   int               shorts;
   double            net;
   double            gp;           // Gross profit
   double            gl;           // Gross loss (absolute)
   double            cum;          // Running cumulative within the period
   double            peak;         // Cumulative peak
   double            dd;           // Max drawdown inside the period (money)
   double            best;
   double            worst;
   double            lots;
  };

//--- Input Parameters
extern string           InpHeader0             = "=== 0. Visual Dashboard Panel (ARCTIC MINIMAL UI) ===";
extern bool             InpShowPanel           = true;           // Enable Left Command HUD Panel
extern bool             InpShowEquityPanel     = true;           // Enable In-Panel Equity Curve Widget
extern bool             InpShowProfitPanel     = true;           // Enable Profit Analyser Tracker Panel
extern bool             InpEnableNeonEffect    = false;          // (Legacy - Arctic UI is always flat)
extern bool             InpShowSwingLines      = true;           // Draw Fractal Swing Lines on Chart
extern bool             InpApplyChartTheme     = true;           // Apply TradingView Slate Chart Theme on Init
extern color            InpPanelBgColor        = C'18,22,31';    // Panel Background Color (#12161F)
extern color            InpPanelCardColor      = C'28,35,49';    // Inner Card Background Color (#1C2331)
extern color            InpPanelHeaderColor    = C'127,178,217'; // Panel Primary Accent Color (#7FB2D9)
extern color            InpPanelTextColor      = C'235,242,252'; // Primary Text Color (#EBF2FC)
extern color            InpPanelMutedColor     = C'126,139,163'; // Muted Label Color (#7E8BA3)
extern int              InpPanelX              = 0;              // Left Panel X Position (Pixels)
extern int              InpPanelY              = 0;              // Left Panel Y Position (Pixels)
extern int              InpEqPanelMarginX      = 0;              // Right Panels Right Margin (Pixels)
extern int              InpEqGapX              = 4;              // Equity card gap from HUD
extern int              InpPaRightInset        = 8;              // Right margin of analyser column
extern int              InpEqPanelMarginY      = 0;              // Equity Panel Bottom Margin (Pixels)
extern int              InpPaPanelY            = 0;              // Profit Analyser Top Y Position (Pixels)
extern bool             InpReservePriceScale   = false;          // MT4 already leaves the price scale out of the chart width
extern bool             InpPaShowPeriodStats   = true;           // Profit Analyser: Day/Week/Month/Total Analytics Block
extern bool             InpShowCandleCountdown = true;           // Candle Countdown (follows current candle)
extern string           InpHeader0b            = "--- Image Icons (MQL4\\Images\\GoldX9Arctic) ---";
extern bool             InpUseImageSkin        = true;           // Use generated BMP icons (else vector icons)
extern string           InpSkinFolder          = "GoldX9Arctic"; // Sub-folder inside MQL4\Images
extern string           InpSkinExt             = ".bmp";         // Icon File Format (.bmp is native for MT4)
extern bool             InpSkinButtonHover     = true;           // (Legacy)
extern color            InpCountdownBgColor    = C'18,22,31';    // Countdown Box Background
extern color            InpCountdownTextColor  = C'168,212,240'; // Countdown Digits Color (#A8D4F0)

extern string           InpHeader1             = "=== 1. Trade Setup ===";
extern int              InpMagicNumber         = 909090;         // EA Base Magic Number (ARCTIC UI)
extern string           InpTradeComment        = "Gold_X9_MT4";    // Order Comment
extern double           InpMaxSpreadPoints     = 100.0;          // Max Allowed Spread (Points)
extern int              InpSlippagePoints      = 30;             // Max Slippage (Points)
extern int              InpFractalMaxSearch    = 200;            // Max Lookback Bars for Swing Points
extern bool             InpCancelOppositePend  = true;           // OCO: Cancel Opposite Pending on Fill
extern int              InpCooldownMinutes     = 5;              // Re-entry Cooldown After Close (Min)
extern int              InpMaxOpenPositions    = 3;              // Max Concurrent Open Positions (0=Unlimited)
extern double           InpMinOrderSpacingPct  = 0.05;           // Min Price Spacing Between Same-Side Orders (%)

extern string           InpHeader2             = "=== 2. Strategy Activation ===";
extern ENUM_TRADE_FREQ  InpTradeFrequency      = FREQ_VERY_HIGH; // Frequency Profile
extern bool             InpRunStrategy1        = true;           // Run Strategy 1 (D1 Swing 25/3)
extern bool             InpRunStrategy2        = true;           // Run Strategy 2 (D1 Swing 15/3)
extern bool             InpRunStrategy3        = true;           // Run Strategy 3 (D1 Swing 7/2)
extern bool             InpRunStrategy4        = true;           // Run Strategy 4 (H4 Trend 12/8)
extern bool             InpRunStrategy5        = true;           // Run Strategy 5 (H1 Room 10/6)
extern bool             InpRunStrategy6        = true;           // Run Strategy 6 (H1 Room 8/5)
extern bool             InpRunStrategy7        = true;           // Run Strategy 7 (H1 Leash 6/4)
extern bool             InpRunStrategy8        = true;           // Run Strategy 8 (H1 Leash 5/3)
extern bool             InpRunStrategy9        = true;           // Run Strategy 9 (M15 Scalp 5/5)

extern string           InpHeader3             = "=== 3. Money Management ===";
extern ENUM_LOT_SIZING  InpLotSizingMethod     = LOT_FIXED;      // Lot Sizing Method
extern int              InpTieredLotsValue     = 50;             // Tiered Meter (1-100)
extern double           InpFixedLotSize        = 0.01;           // Fixed Lot Size
extern double           InpRiskScaleFactor     = 1.0;            // Risk Scale / True Risk (%)
extern double           InpMaxLotCap           = 50.0;           // Maximum Lot Cap Per Order

extern string           InpHeader3b            = "--- Compound Ladder (LOT_COMPOUND) ---";
extern double           InpCompoundBaseLot     = 0.01;           // Starting Lot of the Ladder
extern double           InpCompoundStepLot     = 0.01;           // Lot Added at Every Account Doubling
extern double           InpCompoundStartBalance= 0.0;            // Ladder Base Balance (0 = Auto: Balance at First Run)
extern double           InpCompoundDownBufferPct = 3.0;          // Step-Down Buffer (% Below Level Before Reducing)
extern bool             InpCompoundPersist     = true;           // Remember Base/Level Across Restarts

extern string           InpHeader4             = "=== 4. Risk Safeguards ===";
extern double           InpMaxDailyDDPercent   = 10.0;           // Max Daily Equity Drawdown (%)
extern double           InpMaxTotalDDPercent   = 50.0;           // Max Total/HWM Equity Drawdown (%)
extern bool             InpEnableRandomizer    = false;          // Prop Firm Randomizer Offsets
extern int              InpRandomMaxPoints     = 15;             // Random Point Variation (+/- Points)
extern double           InpPendingExpiryHours  = 4.0;            // Pending Order Expiration (Hours)
extern double           InpMinClearancePct     = 0.02;           // Min Clearance from Swing %

extern string           InpHeader5             = "=== 5. HTML Backtest Report ===";
extern bool             InpGenerateHtmlReport  = true;           // Write HTML report when Tester finishes
extern string           InpHtmlReportName      = "GoldX9_Backtest"; // HTML report file name (no extension)
extern bool             InpHtmlCsvExport       = true;           // Also export ALL trades to CSV
extern string           InpHtmlStressPoints    = "10,25,50";     // Slippage stress levels (points)

extern string           InpHeader6             = "=== 6. Analysis Filters (from 11-month study) ===";
extern string           InpDisableStrategies   = "2,3,9";        // Hard-disable strategies by number (e.g. 2,3,9)
extern string           InpBlockHours          = "11,12,19";     // Blocked entry hours, server time (e.g. 11,12,19)
extern double           InpMaxLossPerTradeUSD  = 14.0;           // Hard money stop per trade in account currency (0=OFF)

//--- Equity Curve & Profit Analyser Constants
#define EQ_MAX_POINTS    500
#define EQ_PANEL_W       486
#define EQ_NARROW_W      415
#define EQ_PANEL_H       250
#define PA_PANEL_W       566
#define PA_ROWS_SHOWN    5
#define PA_AN_BLOCK_H    108
#define PA_SHORT_H       (PA_ROWS_SHOWN * 24 + 130)
#define PA_FULL_H        (PA_SHORT_H + PA_AN_BLOCK_H + 12)
#define PA_PERIODS       4

#define PA_HEAD_H        60
#define PA_FOOT_H        190
#define PA_BODY_TILE     96
#define HUD_TOP_H        586
#define HUD_TOP_H_BIG    646
#define HUD_BODY_TILE    96
#define HUD_CAP_H        18
#define LAYOUT_GAP       12

#define CD_PREFIX        "GoldX9_CD_"
#define SKIN_BTN_MAX     40

//--- Global Variables
SubStrategyConfig m_strategies[9];
bool              m_hour_blocked[24];
int               m_blocked_count = 0;
StrategyRuntime   m_runtime[9];
EquityPoint       m_eq_points[EQ_MAX_POINTS];
int               m_eq_count             = 0;
int               m_eq_closed_trades     = 0;
int               m_last_history_total   = -1;
bool              m_eq_dirty             = true;
double            m_eq_start_balance     = 0.0;
int               m_eq_filter_mode       = 0;
bool              m_eq_show_hwm          = true;
bool              m_eq_minimized         = false;
string            m_eq_res_name          = "";
DailyProfitRow    m_pa_days[];
int               m_pa_day_count         = 0;
int               m_pa_last_hist         = -1;
datetime          m_pa_last_day          = 0;
bool              m_pa_built             = false;
int               m_rep_tickets[];
datetime          m_rep_ct[];
datetime          m_rep_ot[];
double            m_rep_net[];
double            m_rep_lots[];
double            m_rep_dur[];
int               m_rep_type[];
int               m_rep_magic[];
int               m_rep_n               = 0;
int               m_rep_hist_seen       = -1;
int               m_rep_other_sym       = 0;
int               m_rep_bad_magic       = 0;
int               m_rep_pending         = 0;
int               m_rep_hist_total      = 0;
uint              m_rep_snap_ms         = 0;
double            m_comp_base            = 0.0;
int               m_comp_level           = 0;

string            m_sk_btn_name[SKIN_BTN_MAX];
string            m_sk_btn_slug[SKIN_BTN_MAX];
int               m_sk_btn_x[SKIN_BTN_MAX];
int               m_sk_btn_y[SKIN_BTN_MAX];
int               m_sk_btn_w[SKIN_BTN_MAX];
int               m_sk_btn_h[SKIN_BTN_MAX];
int               m_sk_btn_n            = 0;
int               m_sk_hover            = -1;
string            m_sk_last_click       = "";
uint              m_sk_last_click_ms    = 0;
string            m_sk_press            = "";
uint              m_sk_press_ms         = 0;
bool              m_sk_clean            = false;
bool              m_pa_minimized         = false;
double            m_pa_total_lots        = 0.0;
double            m_pa_total_profit      = 0.0;
double            m_pa_total_gain_pct    = 0.0;
int               m_pa_total_wins        = 0;
int               m_pa_total_losses      = 0;
PeriodStat        m_pa_period[PA_PERIODS];
bool              m_pp_built             = false;
int               m_pp_hist              = -1;
datetime          m_pp_day               = 0;
int               m_last_chart_w         = 0;
int               m_last_chart_h         = 0;

int               m_lay_bot             = 0;
int               m_lay_hud_h           = 600;
int               m_lay_eq_x            = 0;
int                 m_lay_eq_w             = 486;
int               m_lay_eq_y            = 0;
int               m_lay_pa_x            = 0;
int               m_lay_pa_w            = PA_PANEL_W;
int               m_lay_pa_h            = 0;
int               m_lay_pa_rows         = 5;
double            m_lay_pa_pitch        = 24.0;
int               m_lay_cw             = 0;
int               m_lay_scale          = -1;
int               m_lay_ch             = 0;
string            m_sig_hud            = "";
string            m_sig_pa             = "";
string            m_sig_eq             = "";

double            m_cd_y                = -1.0;
int               m_cd_x                = -1;

string            g_ord_side[4];
double            g_ord_entry[4];
double            g_ord_sl[4];
double            g_ord_tp[4];
double            g_ord_pl[4];
bool              g_ord_market[4];
bool              g_ord_trail[4];
int               g_ord_n            = 0;
double            m_initial_daily_equity = 0.0;
double            m_peak_equity          = 0.0;
datetime          m_last_day_bar         = 0;
bool              m_daily_halted         = false;
bool              m_total_halted         = false;
bool              m_user_paused          = false;
bool              m_panel_minimized      = false;
bool              m_show_swing_lines     = true;
datetime          m_last_panel_update    = 0;
string            m_gv_prefix            = "";

//--- GUI Object Prefixes
#define GUI_PREFIX    "GoldX9_GUI_"
#define GUI_EQ_PREFIX "GoldX9_EQ_"
#define GUI_PA_PREFIX "GoldX9_PA_"
#define SWING_PREFIX  "GoldX9_SWING_"

//--- Theme Colors (kept for legacy helpers / reports)
#define CLR_POSITIVE      C'0,232,143'
#define CLR_NEGATIVE      C'255,59,92'
#define CLR_WARNING       C'255,184,0'
#define CLR_INFO          C'127,178,217'
#define CLR_LIME          C'0,232,143'
#define CLR_CYAN          C'127,178,217'
#define CLR_ORANGE        C'255,168,0'
#define CLR_MUTED         C'126,139,163'
#define CLR_WHITE         C'255,255,255'
#define CLR_CARD2         C'22,28,40'
#define CLR_ROW_ALT       C'24,30,42'
#define CLR_BORDER        C'43,56,82'
#define CLR_BTN_BG        C'28,35,49'
#define CLR_BTN_BORDER    C'127,178,217'
#define CLR_BTN_RED       C'40,18,24'
#define CLR_BTN_RED_BD    C'255,59,92'
#define CLR_BTN_RED_FG    C'255,59,92'
#define CLR_BTN_RST_BG    C'10,34,26'
#define CLR_BTN_RST_HALT  C'44,16,22'
#define CLR_TRACK_BG      C'13,17,25'
#define CLR_CANVAS_BG     C'24,30,42'
#define CLR_BUY_BTN_FG    C'127,178,217'
#define CLR_SELL_BTN_FG   C'255,59,92'

//--- PREMIUM UI entry points, implemented at the end of this file
bool Arctic_HandleEvent(const int id,const long &lparam,const double &dparam,const string &sparam);
void Arctic_Init();
void Arctic_RenderAll();
void Arctic_RenderCountdown();
void Arctic_CleanAllObjects();

//+------------------------------------------------------------------+
//| Analysis filters: CSV parsing                                    |
//+------------------------------------------------------------------+
bool CsvHasInt(string csv, int value)
  {
   int    len = StringLen(csv);
   string tok = "";
   for(int i = 0; i <= len; i++)
     {
      string ch = (i < len) ? StringSubstr(csv, i, 1) : ",";
      if(ch == "," || ch == ";" || ch == " " || ch == "|" || ch == "/")
        {
         if(StringLen(tok) > 0)
           {
            if((int)StringToInteger(tok) == value)
               return true;
            tok = "";
           }
        }
      else
         tok = tok + ch;
     }
   return false;
  }

//+------------------------------------------------------------------+
//| Parse a CSV int list into an array (returns element count)        |
//+------------------------------------------------------------------+
int ParseCsvInts(string csv, int &out[])
  {
   ArrayResize(out, 0);
   int    len = StringLen(csv);
   int    cnt = 0;
   string tok = "";
   for(int i = 0; i <= len; i++)
     {
      string ch = (i < len) ? StringSubstr(csv, i, 1) : ",";
      if(ch == "," || ch == ";" || ch == " " || ch == "|" || ch == "/")
        {
         if(StringLen(tok) > 0)
           {
            ArrayResize(out, cnt + 1);
            out[cnt] = (int)StringToInteger(tok);
            cnt++;
            tok = "";
           }
        }
      else
         tok = tok + ch;
     }
   return cnt;
  }

//+------------------------------------------------------------------+
//| Apply strategy disable list + hour blacklist (called from OnInit) |
//+------------------------------------------------------------------+
void ApplyAnalysisFilters()
  {
   for(int h = 0; h < 24; h++)
      m_hour_blocked[h] = false;
   m_blocked_count = 0;
   for(int h = 0; h < 24; h++)
     {
      if(CsvHasInt(InpBlockHours, h))
        {
         m_hour_blocked[h] = true;
         m_blocked_count++;
        }
     }

   string dis = "";
   for(int i = 1; i <= 9; i++)
     {
      if(!CsvHasInt(InpDisableStrategies, i))
         continue;
      m_strategies[i - 1].active = false;
      dis = dis + ((StringLen(dis) > 0) ? "," : "") + "S" + IntegerToString(i);
     }

   if(!IsOptimization())
     {
      string s_dis = "none", s_hrs = "none", s_stop = "OFF";
      if(StringLen(dis) > 0)          s_dis = dis;
      if(m_blocked_count > 0)         s_hrs = InpBlockHours;
      if(InpMaxLossPerTradeUSD > 0.0) s_stop = "$" + DoubleToString(InpMaxLossPerTradeUSD, 2);
      Print("Gold X9 analysis filters -> disabled=[", s_dis, "] blocked hours=[", s_hrs,
            "] money stop=", s_stop, " pending expiry=", DoubleToString(InpPendingExpiryHours, 1),
            "h slippage=", IntegerToString(InpSlippagePoints), "pts");
     }
  }

//+------------------------------------------------------------------+
//| Is the current server hour blacklisted for new entries?           |
//+------------------------------------------------------------------+
bool IsEntryHourBlocked()
  {
   if(m_blocked_count <= 0)
      return false;
   int h = TimeHour(TimeCurrent());
   if(h < 0 || h > 23)
      return false;
   return m_hour_blocked[h];
  }

//+------------------------------------------------------------------+
//| Blocked hours: remove leftover EA pendings so they cannot fill    |
//+------------------------------------------------------------------+
void CancelPendingsInBlockedHours()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol()) continue;
      int mg = OrderMagicNumber();
      if(mg <= InpMagicNumber || mg > InpMagicNumber + 9) continue;
      int t = OrderType();
      if(t == OP_BUY || t == OP_SELL) continue;
      bool del_ok = OrderDelete(OrderTicket());
      if(!del_ok) { /* pending already filled or gone - nothing to do */ }
     }
  }

//+------------------------------------------------------------------+
//| Hard money stop: close any EA position whose P/L breaches the cap |
//+------------------------------------------------------------------+
void EnforceMoneyStop()
  {
   if(InpMaxLossPerTradeUSD <= 0.0)
      return;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol()) continue;
      int mg = OrderMagicNumber();
      if(mg <= InpMagicNumber || mg > InpMagicNumber + 9) continue;
      int t = OrderType();
      if(t != OP_BUY && t != OP_SELL) continue;
      double pl = OrderProfit() + OrderSwap() + OrderCommission();
      if(pl > -InpMaxLossPerTradeUSD) continue;

      double px  = (t == OP_BUY) ? NormalizeDouble(Bid, Digits) : NormalizeDouble(Ask, Digits);
      double lot = OrderLots();
      int    tk  = OrderTicket();
      double cap = InpMaxLossPerTradeUSD;
      if(OrderClose(tk, lot, px, InpSlippagePoints, (t == OP_BUY) ? clrOrangeRed : clrDeepSkyBlue))
        {
         if(!IsOptimization())
            Print("Gold X9 money stop: closed #", tk, " P/L=", DoubleToString(pl, 2),
                  " (cap -", DoubleToString(cap, 2), ")");
        }
     }
  }

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Magic Resolution - MUST run before SeedEquityHistory()           |
//|                                                                  |
//| The equity curve is seeded from closed history, and every table   |
//| (KPIs, period stats, strategy rows, open trades) filters that same |
//| magic range. They must agree on the number BEFORE the first scan.  |
//| This used to live inside Arctic_Init(), i.e. AFTER                 |
//| SeedEquityHistory(), and rewrote 909090 -> 777777 on the way.      |
//| Result: a live equity curve next to a panel reading 0 trades.      |
//+------------------------------------------------------------------+
void ResolveMagicNumber()
  {
   //--- The MagmaWarRoom lineage wrote its history under magic 909090 (+1..+9).
   //--- This build defaults to that same number so the Profit Analyzer and the
   //--- equity curve read the SAME closed trades. Do NOT silently substitute a
   //--- different magic here: the curve is seeded from history, and if the
   //--- statistics used a different number than the curve the account would
   //--- show a live curve beside a table of zeros - which is exactly the bug
   //--- this function used to cause by rewriting the magic AFTER the scan.
   if(InpMagicNumber <= 0 || InpMagicNumber > 2000000)
     {
      Print("GOLD X9 PREMIUM: invalid magic ", InpMagicNumber,
            " -> using 909090.");
      InpMagicNumber = 909090;
     }
  }

int OnInit()
  {
   MathSrand((uint)(GetTickCount() + AccountNumber() + InpMagicNumber));

   if(InpPanelX < 0 || InpPanelX > 60)                 InpPanelX = 0;
   if(InpPanelY < 0 || InpPanelY > 60)                 InpPanelY = 0;
   if(InpEqPanelMarginX < 0 || InpEqPanelMarginX > 60) InpEqPanelMarginX = 0;
   if(InpEqPanelMarginY < 0 || InpEqPanelMarginY > 60) InpEqPanelMarginY = 0;

   if(!IsOptimization())
      Print("=== Gold X9 EA BUILD 5.44 ARCTIC UI loaded (MAGIC ", InpMagicNumber, ") ===");

   if(InpApplyChartTheme)
      ApplySlateChartTheme();

   if(IsTesting() && InpGenerateHtmlReport && !IsOptimization())
     {
      Print("Gold X9 HTML report will be saved as: ", ReportBaseName(), ".html");
      Print("  -> ", TerminalInfoString(TERMINAL_DATA_PATH), "\\MQL4\\Files\\");
      Print("  -> ", TerminalInfoString(TERMINAL_COMMONDATA_PATH), "\\Files\\");
     }

   //--- IMPORTANT: resolve the magic BEFORE anything reads history or builds
   //--- the global-variable prefix. This used to live in Arctic_Init(), which
   //--- runs AFTER SeedEquityHistory(); the curve was therefore seeded with
   //--- the OLD magic and drew real trades, while every panel downstream used
   //--- the NEW magic and matched nothing (0 trades, 0.0% win rate).
   ResolveMagicNumber();

   m_gv_prefix        = StringFormat("GX9_%d_%s_%d_", AccountNumber(), Symbol(), InpMagicNumber);
   m_eq_res_name      = "::GoldX9_Eq_" + IntegerToString(ChartID()) + "_" + IntegerToString(InpMagicNumber);
   m_show_swing_lines = InpShowSwingLines;

   //--- Clean any stale GUI / chart objects from previous versions
   ObjectsDeleteAll(0, GUI_PREFIX);

   LoadOrInitEquityState();
   InitSubStrategies();
   ApplyAnalysisFilters();
   InitCompoundLadder();
   ResetRuntimeCache();
   SeedEquityHistory();

   m_last_chart_w = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   m_last_chart_h = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);

   bool can_render = (!IsTesting() || IsVisualMode());
   if(can_render)
     {
      Arctic_Init();
      Arctic_RenderAll();
      ChartRedraw(0);
     }

   if(!IsTesting() && !IsOptimization())
      EventSetMillisecondTimer(250);

   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);

   Print("Gold X9 PREMIUM UI: every panel is a ResourceCreate() ARGB bitmap ",
         "(exact pixel size) + OBJ_LABEL text layer; no external image files needed.");

   Print("Gold X9 EA MT4 v5.44 ARCTIC MINIMAL Initialized.");
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   if(IsTesting())
      MaybeWriteBacktestHtmlReport();

   ObjectsDeleteAll(0, GUI_PREFIX);
   ObjectsDeleteAll(0, CD_PREFIX);
   ObjectsDeleteAll(0, SWING_PREFIX);
   Arctic_CleanAllObjects();
   EventKillTimer();
   if(StringLen(m_eq_res_name) > 0)
      ResourceFree(m_eq_res_name);
   ChartRedraw(0);
   Print("Gold X9 EA MT4 ARCTIC Deinitialized (Reason: ", reason, ").");
  }

//+------------------------------------------------------------------+
//| Timer: keep the candle countdown exact between ticks             |
//+------------------------------------------------------------------+
void OnTimer()
  {
   //--- layout watchdog (no ticks when market is closed)
   int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(cw > 0 && ch > 0 && (cw != m_lay_cw || ch != m_lay_ch))
     {
      m_lay_cw = cw;
      m_lay_ch = ch;
      m_cd_y = -1.0;
      Arctic_RenderAll();
      ChartRedraw(0);
     }

   if(!InpShowCandleCountdown)
      return;
   Arctic_RenderCountdown();
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Strategy Tester completion hook                                  |
//+------------------------------------------------------------------+
double OnTester()
  {
   MaybeWriteBacktestHtmlReport();
   return(0.0);
  }

//+------------------------------------------------------------------+
//| Hide the native scales so the dashboard can paint its own ruler   |
//+------------------------------------------------------------------+
void ApplyPremiumChartFraming()
  {
   if(IsOptimization()) return;

   color plot_bg = C'5,7,10';            // PU_CHART; duplicated because the UI
                                         // include is compiled after this code
   ChartSetInteger(0, CHART_SHOW_PRICE_SCALE, false);
   ChartSetInteger(0, CHART_COLOR_BACKGROUND, plot_bg);
   ChartSetInteger(0, CHART_COLOR_VOLUME, plot_bg);
   ChartSetInteger(0, CHART_COLOR_GRID, plot_bg);
   ChartSetInteger(0, CHART_SHOW_PERIOD_SEP, false);
   //--- MT4 has no shift-size property (that is MT5); the empty right margin
   //--- comes from the dashboard's own plot window
   ChartSetInteger(0, CHART_SHIFT, true);
   ChartSetInteger(0, CHART_AUTOSCROLL, true);

   //--- the dashboard draws its own ruler, so the native one stays off
   ChartSetInteger(0, CHART_SHOW_PRICE_SCALE, false);

   //--- Keep the chart itself interactive. If any dashboard object were
   //--- selectable it would take the wheel and drag away from the chart, which
   //--- is exactly what "I can't zoom in or out" was: BUILD r9 made the panel
   //--- bitmaps selectable (and therefore movable). The bitmaps are
   //--- non-selectable again and clicks are delivered by invisible OBJ_BUTTON
   //--- hotspots, so the wheel and drag must reach the chart untouched.
   ChartSetInteger(0, CHART_MOUSE_SCROLL, true);

   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Apply TradingView Slate Pro MT4 Chart Theme                      |
//+------------------------------------------------------------------+
void ApplySlateChartTheme()
  {
   ChartSetInteger(0, CHART_MODE, CHART_CANDLES);
   ChartSetInteger(0, CHART_SHOW_GRID, false);
   ChartSetInteger(0, CHART_AUTOSCROLL, true);
   ChartSetInteger(0, CHART_SHIFT, true);
   ChartSetInteger(0, CHART_FOREGROUND, false);

   //--- Gold X9 PREMIUM palette: obsidian plot, metallic gold accents
   color bg    = C'5,7,10';      // #05070A chart canvas
   color fg    = C'92,101,114';  // #5C6572 scale labels
   color grid  = C'30,35,43';    // #1E232B hairlines
   color bull  = C'34,226,122';  // #22E27A
   color bear  = C'255,74,92';   // #FF4A5C

   ChartSetInteger(0, CHART_COLOR_BACKGROUND, bg);
   ChartSetInteger(0, CHART_COLOR_FOREGROUND, fg);
   ChartSetInteger(0, CHART_COLOR_GRID, grid);
   ChartSetInteger(0, CHART_COLOR_CHART_UP, bull);
   ChartSetInteger(0, CHART_COLOR_CHART_DOWN, bear);
   ChartSetInteger(0, CHART_COLOR_CANDLE_BULL, bull);
   ChartSetInteger(0, CHART_COLOR_CANDLE_BEAR, bear);
   ChartSetInteger(0, CHART_COLOR_CHART_LINE, fg);
   ChartSetInteger(0, CHART_COLOR_VOLUME, C'54,60,78');
   ChartSetInteger(0, CHART_COLOR_BID, bull);
   ChartSetInteger(0, CHART_COLOR_ASK, bear);

   //--- The dashboard paints its own ruler inside the chart bezel, so the
   //--- native scales are hidden and the plot is shifted into the frame.
   ApplyPremiumChartFraming();
  }

//+------------------------------------------------------------------+
//| Chart Event Handler (ARCTIC UI dispatch + resize)                |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   //--- ARCTIC UI: handle all dashboard clicks first
   if(Arctic_HandleEvent(id, lparam, dparam, sparam))
      return;

   //--- Reposition panels on chart resize
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
      int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
      if(cw > 0 && ch > 0 && (cw != m_last_chart_w || ch != m_last_chart_h))
        {
         m_last_chart_w = cw;
         m_last_chart_h = ch;
         m_cd_y = -1.0;
         Arctic_RenderAll();
         ChartRedraw(0);
        }
      return;
     }
  }

//+------------------------------------------------------------------+
//| Load or Initialize Persistent Equity & HWM State                 |
//+------------------------------------------------------------------+
void LoadOrInitEquityState()
  {
   datetime today_bar = iTime(Symbol(), PERIOD_D1, 0);
   double eq = AccountEquity();

   if(IsTesting() || IsOptimization())
     {
      m_last_day_bar = today_bar;
      m_initial_daily_equity = eq;
      m_peak_equity = MathMax(AccountBalance(), eq);
      return;
     }

   string gv_day    = m_gv_prefix + "DAY";
   string gv_day_eq = m_gv_prefix + "DAY_EQ";
   string gv_peak   = m_gv_prefix + "PEAK_EQ";

   if(GlobalVariableCheck(gv_day) && GlobalVariableCheck(gv_day_eq) && (datetime)GlobalVariableGet(gv_day) == today_bar)
     {
      m_last_day_bar = today_bar;
      m_initial_daily_equity = GlobalVariableGet(gv_day_eq);
     }
   else
     {
      m_last_day_bar = today_bar;
      m_initial_daily_equity = eq;
      GlobalVariableSet(gv_day, (double)today_bar);
      GlobalVariableSet(gv_day_eq, eq);
     }

   if(GlobalVariableCheck(gv_peak))
      m_peak_equity = MathMax(GlobalVariableGet(gv_peak), eq);
   else
      m_peak_equity = MathMax(AccountBalance(), eq);

   GlobalVariableSet(gv_peak, m_peak_equity);
  }

//+------------------------------------------------------------------+
//| Reset Runtime Cache                                              |
//+------------------------------------------------------------------+
void ResetRuntimeCache()
  {
   for(int i = 0; i < 9; i++)
     {
      m_runtime[i].last_bar_time = 0;
      m_runtime[i].cached_swing_high = 0.0;
      m_runtime[i].cached_swing_low  = 0.0;
      m_runtime[i].cached_valid      = false;
      m_runtime[i].last_close_time   = 0;
     }
  }

//+------------------------------------------------------------------+
//| Initialize Sub-Strategy Presets                                  |
//+------------------------------------------------------------------+
void InitSubStrategies()
  {
   // Strategy 1 (D1 Heavy Swing)
   m_strategies[0].id = 1; m_strategies[0].name = "D1 Heavy Swing"; m_strategies[0].short_name = "S1 D1"; m_strategies[0].tf = PERIOD_D1;
   m_strategies[0].fractal_left = 25; m_strategies[0].fractal_right = 3;
   m_strategies[0].buy_offset_pct = -0.15; m_strategies[0].sell_offset_pct = 0.15;
   m_strategies[0].stop_loss_pct = 3.5; m_strategies[0].take_profit_pct = 1.2;
   m_strategies[0].breakeven_trigger_pct = 0.3; m_strategies[0].breakeven_lock_pct = 0.05;
   m_strategies[0].trailing_trigger_pct = 0.5; m_strategies[0].trailing_dist_pct = 0.4;
   m_strategies[0].max_trailing_pct = 2.0; m_strategies[0].salvage_trigger_pct = 1.5;
   m_strategies[0].salvage_target_pct = -0.20; m_strategies[0].risk_weight = 0.15;

   // Strategy 2 (D1 Mid Swing)
   m_strategies[1].id = 2; m_strategies[1].name = "D1 Mid Swing"; m_strategies[1].short_name = "S2 D1"; m_strategies[1].tf = PERIOD_D1;
   m_strategies[1].fractal_left = 15; m_strategies[1].fractal_right = 3;
   m_strategies[1].buy_offset_pct = -0.12; m_strategies[1].sell_offset_pct = 0.12;
   m_strategies[1].stop_loss_pct = 3.0; m_strategies[1].take_profit_pct = 1.0;
   m_strategies[1].breakeven_trigger_pct = 0.25; m_strategies[1].breakeven_lock_pct = 0.04;
   m_strategies[1].trailing_trigger_pct = 0.4; m_strategies[1].trailing_dist_pct = 0.35;
   m_strategies[1].max_trailing_pct = 1.8; m_strategies[1].salvage_trigger_pct = 1.2;
   m_strategies[1].salvage_target_pct = -0.18; m_strategies[1].risk_weight = 0.13;

   // Strategy 3 (D1 Fast Swing)
   m_strategies[2].id = 3; m_strategies[2].name = "D1 Fast Swing"; m_strategies[2].short_name = "S3 D1"; m_strategies[2].tf = PERIOD_D1;
   m_strategies[2].fractal_left = 7; m_strategies[2].fractal_right = 2;
   m_strategies[2].buy_offset_pct = -0.10; m_strategies[2].sell_offset_pct = 0.10;
   m_strategies[2].stop_loss_pct = 2.5; m_strategies[2].take_profit_pct = 0.85;
   m_strategies[2].breakeven_trigger_pct = 0.2; m_strategies[2].breakeven_lock_pct = 0.03;
   m_strategies[2].trailing_trigger_pct = 0.35; m_strategies[2].trailing_dist_pct = 0.3;
   m_strategies[2].max_trailing_pct = 1.5; m_strategies[2].salvage_trigger_pct = 1.0;
   m_strategies[2].salvage_target_pct = -0.15; m_strategies[2].risk_weight = 0.12;

   // Strategy 4 (H4 Trend Breakout)
   m_strategies[3].id = 4; m_strategies[3].name = "H4 Trend Breakout"; m_strategies[3].short_name = "S4 H4"; m_strategies[3].tf = PERIOD_H4;
   m_strategies[3].fractal_left = 12; m_strategies[3].fractal_right = 8;
   m_strategies[3].buy_offset_pct = -0.09; m_strategies[3].sell_offset_pct = 0.09;
   m_strategies[3].stop_loss_pct = 2.2; m_strategies[3].take_profit_pct = 0.8;
   m_strategies[3].breakeven_trigger_pct = 0.15; m_strategies[3].breakeven_lock_pct = 0.03;
   m_strategies[3].trailing_trigger_pct = 0.3; m_strategies[3].trailing_dist_pct = 0.25;
   m_strategies[3].max_trailing_pct = 1.2; m_strategies[3].salvage_trigger_pct = 1.0;
   m_strategies[3].salvage_target_pct = -0.15; m_strategies[3].risk_weight = 0.12;

   // Strategy 5 (H1 Room Wide)
   m_strategies[4].id = 5; m_strategies[4].name = "H1 Room Wide"; m_strategies[4].short_name = "S5 H1"; m_strategies[4].tf = PERIOD_H1;
   m_strategies[4].fractal_left = 10; m_strategies[4].fractal_right = 6;
   m_strategies[4].buy_offset_pct = -0.08; m_strategies[4].sell_offset_pct = 0.08;
   m_strategies[4].stop_loss_pct = 2.0; m_strategies[4].take_profit_pct = 0.75;
   m_strategies[4].breakeven_trigger_pct = 0.12; m_strategies[4].breakeven_lock_pct = 0.025;
   m_strategies[4].trailing_trigger_pct = 0.25; m_strategies[4].trailing_dist_pct = 0.2;
   m_strategies[4].max_trailing_pct = 1.0; m_strategies[4].salvage_trigger_pct = 1.0;
   m_strategies[4].salvage_target_pct = -0.15; m_strategies[4].risk_weight = 0.11;

   // Strategy 6 (H1 Room Mid)
   m_strategies[5].id = 6; m_strategies[5].name = "H1 Room Mid"; m_strategies[5].short_name = "S6 H1"; m_strategies[5].tf = PERIOD_H1;
   m_strategies[5].fractal_left = 8; m_strategies[5].fractal_right = 5;
   m_strategies[5].buy_offset_pct = -0.08; m_strategies[5].sell_offset_pct = 0.08;
   m_strategies[5].stop_loss_pct = 2.0; m_strategies[5].take_profit_pct = 0.7;
   m_strategies[5].breakeven_trigger_pct = 0.1; m_strategies[5].breakeven_lock_pct = 0.025;
   m_strategies[5].trailing_trigger_pct = 0.2; m_strategies[5].trailing_dist_pct = 0.2;
   m_strategies[5].max_trailing_pct = 1.0; m_strategies[5].salvage_trigger_pct = 1.0;
   m_strategies[5].salvage_target_pct = -0.15; m_strategies[5].risk_weight = 0.10;

   // Strategy 7 (H1 Tight Leash)
   m_strategies[6].id = 7; m_strategies[6].name = "H1 Tight Leash"; m_strategies[6].short_name = "S7 H1"; m_strategies[6].tf = PERIOD_H1;
   m_strategies[6].fractal_left = 6; m_strategies[6].fractal_right = 4;
   m_strategies[6].buy_offset_pct = -0.07; m_strategies[6].sell_offset_pct = 0.07;
   m_strategies[6].stop_loss_pct = 1.8; m_strategies[6].take_profit_pct = 0.65;
   m_strategies[6].breakeven_trigger_pct = 0.1; m_strategies[6].breakeven_lock_pct = 0.02;
   m_strategies[6].trailing_trigger_pct = 0.18; m_strategies[6].trailing_dist_pct = 0.18;
   m_strategies[6].max_trailing_pct = 0.9; m_strategies[6].salvage_trigger_pct = 0.9;
   m_strategies[6].salvage_target_pct = -0.12; m_strategies[6].risk_weight = 0.09;

   // Strategy 8 (H1 Scalp Leash)
   m_strategies[7].id = 8; m_strategies[7].name = "H1 Scalp Leash"; m_strategies[7].short_name = "S8 H1"; m_strategies[7].tf = PERIOD_H1;
   m_strategies[7].fractal_left = 5; m_strategies[7].fractal_right = 3;
   m_strategies[7].buy_offset_pct = -0.06; m_strategies[7].sell_offset_pct = 0.06;
   m_strategies[7].stop_loss_pct = 1.5; m_strategies[7].take_profit_pct = 0.6;
   m_strategies[7].breakeven_trigger_pct = 0.08; m_strategies[7].breakeven_lock_pct = 0.02;
   m_strategies[7].trailing_trigger_pct = 0.15; m_strategies[7].trailing_dist_pct = 0.15;
   m_strategies[7].max_trailing_pct = 0.8; m_strategies[7].salvage_trigger_pct = 0.8;
   m_strategies[7].salvage_target_pct = -0.10; m_strategies[7].risk_weight = 0.08;

   // Strategy 9 (M15 Benchmark Base)
   m_strategies[8].id = 9; m_strategies[8].name = "M15 Base Benchmark"; m_strategies[8].short_name = "S9 M15"; m_strategies[8].tf = PERIOD_M15;
   m_strategies[8].fractal_left = 5; m_strategies[8].fractal_right = 5;
   m_strategies[8].buy_offset_pct = -0.08; m_strategies[8].sell_offset_pct = 0.08;
   m_strategies[8].stop_loss_pct = 2.0; m_strategies[8].take_profit_pct = 0.7;
   m_strategies[8].breakeven_trigger_pct = 0.1; m_strategies[8].breakeven_lock_pct = 0.025;
   m_strategies[8].trailing_trigger_pct = 0.2; m_strategies[8].trailing_dist_pct = 0.2;
   m_strategies[8].max_trailing_pct = 1.0; m_strategies[8].salvage_trigger_pct = 1.0;
   m_strategies[8].salvage_target_pct = -0.15; m_strategies[8].risk_weight = 0.10;

   // Profile Activation
   for(int i = 0; i < 9; i++)
     {
      if(InpTradeFrequency == FREQ_EXTREMELY_LOW)      m_strategies[i].active = (i < 3);
      else if(InpTradeFrequency == FREQ_LOW)           m_strategies[i].active = (i < 5);
      else if(InpTradeFrequency == FREQ_MODERATE)      m_strategies[i].active = (i < 7);
      else if(InpTradeFrequency == FREQ_HIGH)          m_strategies[i].active = (i < 8);
      else if(InpTradeFrequency == FREQ_VERY_HIGH)     m_strategies[i].active = true;
      else
        {
         if(i == 0) m_strategies[i].active = InpRunStrategy1;
         if(i == 1) m_strategies[i].active = InpRunStrategy2;
         if(i == 2) m_strategies[i].active = InpRunStrategy3;
         if(i == 3) m_strategies[i].active = InpRunStrategy4;
         if(i == 4) m_strategies[i].active = InpRunStrategy5;
         if(i == 5) m_strategies[i].active = InpRunStrategy6;
         if(i == 6) m_strategies[i].active = InpRunStrategy7;
         if(i == 7) m_strategies[i].active = InpRunStrategy8;
         if(i == 8) m_strategies[i].active = InpRunStrategy9;
        }
     }
  }

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
  {
   //--- Keep an independent record of every closed EA trade (tester + live)
   HarvestClosedTrades(false);
   if(IsTesting())
      MaybeSnapshotReport();

   datetime today_bar = iTime(Symbol(), PERIOD_D1, 0);
   if(today_bar != m_last_day_bar && today_bar > 0)
     {
      m_initial_daily_equity = AccountEquity();
      m_last_day_bar = today_bar;
      m_daily_halted = false;
      m_eq_dirty = true;
      if(!IsTesting() && !IsOptimization())
        {
         GlobalVariableSet(m_gv_prefix + "DAY", (double)today_bar);
         GlobalVariableSet(m_gv_prefix + "DAY_EQ", m_initial_daily_equity);
        }
     }

   double eq = AccountEquity();
   if(eq > m_peak_equity)
     {
      m_peak_equity = eq;
      if(!IsTesting() && !IsOptimization())
         GlobalVariableSet(m_gv_prefix + "PEAK_EQ", m_peak_equity);
     }

   bool can_render = (!IsTesting() || IsVisualMode());
   if(can_render)
      Arctic_RenderCountdown();
   bool eq_updated = SyncClosedTradeEquityCurve(false);

   if(CheckDrawdownBreach())
     {
      if(SyncClosedTradeEquityCurve(false))
         eq_updated = true;
      if(can_render && (eq_updated || m_eq_dirty || (TimeCurrent() - m_last_panel_update >= 1)))
        {
         Arctic_RenderAll();
         m_eq_dirty = false;
         ChartRedraw(0);
         m_last_panel_update = TimeCurrent();
        }
      return;
     }

   UpdateCompoundLadder();
   ManageOpenPositions();
   EnforceMoneyStop();
   CleanExpiredPendingOrders();
   if(InpCancelOppositePend)
      CancelOppositePendingOnFill();

   bool hour_blocked = IsEntryHourBlocked();
   if(hour_blocked)
      CancelPendingsInBlockedHours();

   double spread_points = (Ask - Bid) / Point;
   if(!m_user_paused && !hour_blocked && spread_points <= InpMaxSpreadPoints)
     {
      for(int i = 0; i < 9; i++)
        {
         if(!m_strategies[i].active)
            continue;

         int magic = InpMagicNumber + m_strategies[i].id;
         ProcessStrategy(i, m_strategies[i], magic);
        }
     }

   //--- Re-check history after trade management in case a trade just closed
   if(SyncClosedTradeEquityCurve(false))
      eq_updated = true;

   if(can_render && (eq_updated || m_eq_dirty || (TimeCurrent() - m_last_panel_update >= 1)))
     {
      if(m_show_swing_lines)
         RenderSwingLines();
      Arctic_RenderAll();
      m_eq_dirty = false;
      ChartRedraw(0);
      m_last_panel_update = TimeCurrent();
     }
  }

//+------------------------------------------------------------------+
//| Drawdown Safeguard Check (Daily & HWM Total DD)                  |
//+------------------------------------------------------------------+
bool CheckDrawdownBreach()
  {
   if(m_daily_halted || m_total_halted)
      return true;

   double current_equity = AccountEquity();
   double daily_dd = (m_initial_daily_equity > 0.0) ? ((m_initial_daily_equity - current_equity) / m_initial_daily_equity) * 100.0 : 0.0;
   if(daily_dd >= InpMaxDailyDDPercent)
     {
      Print(StringFormat("CRITICAL: Daily Drawdown limit hit (%.2f%%). Halting trading today.", daily_dd));
      CloseAllPositionsAndOrders();
      m_daily_halted = true;
      return true;
     }

   double ref_peak = (m_peak_equity > 0.0) ? m_peak_equity : MathMax(AccountBalance(), current_equity);
   double total_dd = (ref_peak > 0.0) ? ((ref_peak - current_equity) / ref_peak) * 100.0 : 0.0;
   if(total_dd >= InpMaxTotalDDPercent)
     {
      Print(StringFormat("CRITICAL: Total HWM Drawdown limit hit (%.2f%%). Halting trading.", total_dd));
      CloseAllPositionsAndOrders();
      m_total_halted = true;
      return true;
     }

   return false;
  }

//+------------------------------------------------------------------+
//| Manual Halt Reset — Re-Anchor DD Baselines & Resume Trading      |
//+------------------------------------------------------------------+
void ResetHaltAndResumeTrading()
  {
   double eq = AccountEquity();
   datetime today_bar = iTime(Symbol(), PERIOD_D1, 0);

   m_daily_halted         = false;
   m_total_halted         = false;
   m_user_paused          = false;
   m_initial_daily_equity = eq;
   m_peak_equity          = eq;
   if(today_bar > 0)
      m_last_day_bar = today_bar;

   for(int i = 0; i < 9; i++)
      m_runtime[i].last_close_time = 0;

   if(!IsTesting() && !IsOptimization())
     {
      GlobalVariableSet(m_gv_prefix + "DAY", (double)m_last_day_bar);
      GlobalVariableSet(m_gv_prefix + "DAY_EQ", m_initial_daily_equity);
      GlobalVariableSet(m_gv_prefix + "PEAK_EQ", m_peak_equity);
     }

   Print(StringFormat("Gold X9: HALT RESET by user — Daily & HWM DD baselines re-anchored to $%.2f. Trading ACTIVE.", eq));
  }

//+------------------------------------------------------------------+
//| Close All EA Orders and Positions (MT4)                          |
//+------------------------------------------------------------------+
void CloseAllPositionsAndOrders()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;

      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;

      RefreshRates();
      int type = OrderType();
      if(type == OP_BUY)
        {
         if(!OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(Bid, Digits), InpSlippagePoints, clrRed))
            Print("Error closing buy order #", OrderTicket(), ": ", GetLastError());
        }
      else if(type == OP_SELL)
        {
         if(!OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(Ask, Digits), InpSlippagePoints, clrRed))
            Print("Error closing sell order #", OrderTicket(), ": ", GetLastError());
        }
      else if(type > OP_SELL)
        {
         if(!OrderDelete(OrderTicket()))
            Print("Error deleting pending order #", OrderTicket(), ": ", GetLastError());
        }
     }
  }

//+------------------------------------------------------------------+
//| Close Positions By Type (OP_BUY or OP_SELL)                      |
//+------------------------------------------------------------------+
void ClosePositionsByType(int close_type)
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() != close_type)
         continue;

      RefreshRates();
      if(close_type == OP_BUY)
        {
         if(!OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(Bid, Digits), InpSlippagePoints, clrRed))
            Print("Close BUY error #", OrderTicket(), ": ", GetLastError());
        }
      else if(close_type == OP_SELL)
        {
         if(!OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(Ask, Digits), InpSlippagePoints, clrRed))
            Print("Close SELL error #", OrderTicket(), ": ", GetLastError());
        }
     }
  }

//+------------------------------------------------------------------+
//| Delete All Pending Orders for EA                                 |
//+------------------------------------------------------------------+
void DeleteAllPendingOrders()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
        {
         if(!OrderDelete(OrderTicket()))
            Print("Delete pending error #", OrderTicket(), ": ", GetLastError());
        }
     }
  }

//+------------------------------------------------------------------+
//| Apply Breakeven to All Eligible Open Positions                   |
//+------------------------------------------------------------------+
void ApplyBreakevenAll()
  {
   double stop_level = MathMax((double)MarketInfo(Symbol(), MODE_STOPLEVEL), 1.0) * Point;
   double freeze_level = (double)MarketInfo(Symbol(), MODE_FREEZELEVEL) * Point;
   double min_dist = MathMax(stop_level, freeze_level);

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      int type = OrderType();
      if(type > OP_SELL)
         continue;

      int strat_index = (magic - InpMagicNumber) - 1;
      SubStrategyConfig strat = m_strategies[strat_index];
      RefreshRates();
      double open_price = OrderOpenPrice();
      double current_sl = NormalizeDouble(OrderStopLoss(), Digits);
      double current_tp = NormalizeDouble(OrderTakeProfit(), Digits);

      if(type == OP_BUY)
        {
         double profit_pct = ((Bid - open_price) / open_price) * 100.0;
         if(profit_pct >= strat.breakeven_trigger_pct)
           {
            double new_sl = NormalizeDouble(open_price * (1.0 + (strat.breakeven_lock_pct / 100.0)), Digits);
            if(new_sl <= Bid - min_dist && (current_sl == 0.0 || new_sl >= current_sl + Point))
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrDodgerBlue))
                  Print("BE All Buy Error #", OrderTicket(), ": ", GetLastError());
           }
        }
      else if(type == OP_SELL)
        {
         double profit_pct = ((open_price - Ask) / open_price) * 100.0;
         if(profit_pct >= strat.breakeven_trigger_pct)
           {
            double new_sl = NormalizeDouble(open_price * (1.0 - (strat.breakeven_lock_pct / 100.0)), Digits);
            if(new_sl >= Ask + min_dist && (current_sl == 0.0 || new_sl <= current_sl - Point))
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrDodgerBlue))
                  Print("BE All Sell Error #", OrderTicket(), ": ", GetLastError());
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Apply Trailing to All Eligible Open Positions                    |
//+------------------------------------------------------------------+
void ApplyTrailingAll()
  {
   double stop_level = MathMax((double)MarketInfo(Symbol(), MODE_STOPLEVEL), 1.0) * Point;
   double freeze_level = (double)MarketInfo(Symbol(), MODE_FREEZELEVEL) * Point;
   double min_dist = MathMax(stop_level, freeze_level);

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      int type = OrderType();
      if(type > OP_SELL)
         continue;

      int strat_index = (magic - InpMagicNumber) - 1;
      SubStrategyConfig strat = m_strategies[strat_index];
      RefreshRates();
      double open_price = OrderOpenPrice();
      double current_sl = NormalizeDouble(OrderStopLoss(), Digits);
      double current_tp = NormalizeDouble(OrderTakeProfit(), Digits);

      if(type == OP_BUY)
        {
         double profit_pct = ((Bid - open_price) / open_price) * 100.0;
         if(profit_pct >= strat.trailing_trigger_pct)
           {
            double max_sl = NormalizeDouble(open_price * (1.0 + (strat.max_trailing_pct / 100.0)), Digits);
            double new_sl = NormalizeDouble(Bid * (1.0 - (strat.trailing_dist_pct / 100.0)), Digits);
            if(new_sl > max_sl) new_sl = max_sl;
            if(new_sl <= Bid - min_dist && (current_sl == 0.0 || new_sl >= current_sl + Point))
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrLimeGreen))
                  Print("Trail All Buy Error #", OrderTicket(), ": ", GetLastError());
           }
        }
      else if(type == OP_SELL)
        {
         double profit_pct = ((open_price - Ask) / open_price) * 100.0;
         if(profit_pct >= strat.trailing_trigger_pct)
           {
            double min_sl = NormalizeDouble(open_price * (1.0 - (strat.max_trailing_pct / 100.0)), Digits);
            double new_sl = NormalizeDouble(Ask * (1.0 + (strat.trailing_dist_pct / 100.0)), Digits);
            if(new_sl < min_sl) new_sl = min_sl;
            if(new_sl >= Ask + min_dist && (current_sl == 0.0 || new_sl <= current_sl - Point))
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrLimeGreen))
                  Print("Trail All Sell Error #", OrderTicket(), ": ", GetLastError());
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| OCO: Cancel Opposite Pending Order When One Side Fills           |
//+------------------------------------------------------------------+
void CancelOppositePendingOnFill()
  {
   for(int s = 0; s < 9; s++)
     {
      int magic = InpMagicNumber + m_strategies[s].id;
      bool has_open_pos = false;

      for(int i = 0; i < OrdersTotal(); i++)
        {
         if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
           {
            if(OrderSymbol() == Symbol() && OrderMagicNumber() == magic && OrderType() <= OP_SELL)
              {
               has_open_pos = true;
               break;
              }
           }
        }

      if(!has_open_pos)
         continue;

      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
           {
            if(OrderSymbol() == Symbol() && OrderMagicNumber() == magic && OrderType() > OP_SELL)
              {
               if(!OrderDelete(OrderTicket()))
                  Print("OCO OrderDelete Error #", OrderTicket(), ": ", GetLastError());
              }
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Process Strategy Logic & Swing Detection                         |
//+------------------------------------------------------------------+
void ProcessStrategy(int idx, SubStrategyConfig &strat, int magic)
  {
   int active_count = 0;
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
        {
         if(OrderSymbol() == Symbol() && OrderMagicNumber() == magic)
            active_count++;
        }
     }

   if(active_count > 0)
      return;

   if(InpMaxOpenPositions > 0 && CountTotalEAOpenPositions() >= InpMaxOpenPositions)
      return;

   // Cooldown check after recent close on this magic
   if(InpCooldownMinutes > 0)
     {
      datetime last_close = GetLastCloseTimeForMagic(magic);
      if(last_close > 0 && (TimeCurrent() - last_close) < InpCooldownMinutes * 60)
         return;
     }

   double swing_high = 0.0, swing_low = 0.0;
   if(!GetCachedFractalSwing(idx, strat.tf, strat.fractal_left, strat.fractal_right, swing_high, swing_low))
      return;

   RefreshRates();
   double clearance_dist = (InpMinClearancePct / 100.0) * Ask;
   double stop_level = MathMax((double)MarketInfo(Symbol(), MODE_STOPLEVEL), 1.0) * Point;

   // Buy Stop Setup
   if(swing_high > 0.0 && (swing_high - Ask) > clearance_dist)
     {
      double buy_entry = swing_high * (1.0 + (strat.buy_offset_pct / 100.0));
      if(InpEnableRandomizer && InpRandomMaxPoints > 0)
         buy_entry += GetRandomPointOffset() * Point;

      buy_entry = NormalizeDouble(buy_entry, Digits);

      if(buy_entry > Ask + stop_level && !HasNearbyOrder(OP_BUY, buy_entry))
        {
         double sl = NormalizeDouble(buy_entry * (1.0 - (strat.stop_loss_pct / 100.0)), Digits);
         double tp = NormalizeDouble(buy_entry * (1.0 + (strat.take_profit_pct / 100.0)), Digits);
         if((buy_entry - sl) >= stop_level && (tp - buy_entry) >= stop_level)
           {
            double lot_size = CalculateLotSize(strat.risk_weight, buy_entry, sl);
            if(AccountFreeMarginCheck(Symbol(), OP_BUY, lot_size) > 0 && GetLastError() != 134)
              {
               int res = OrderSend(Symbol(), OP_BUYSTOP, lot_size, buy_entry, InpSlippagePoints, sl, tp, InpTradeComment, magic, 0, clrDodgerBlue);
               if(res < 0) Print("OrderSend BuyStop Error (S", strat.id, "): ", GetLastError());
              }
           }
        }
     }

   // Sell Stop Setup
   if(swing_low > 0.0 && (Bid - swing_low) > clearance_dist)
     {
      double sell_entry = swing_low * (1.0 - (strat.sell_offset_pct / 100.0));
      if(InpEnableRandomizer && InpRandomMaxPoints > 0)
         sell_entry += GetRandomPointOffset() * Point;

      sell_entry = NormalizeDouble(sell_entry, Digits);

      if(sell_entry < Bid - stop_level && !HasNearbyOrder(OP_SELL, sell_entry))
        {
         double sl = NormalizeDouble(sell_entry * (1.0 + (strat.stop_loss_pct / 100.0)), Digits);
         double tp = NormalizeDouble(sell_entry * (1.0 - (strat.take_profit_pct / 100.0)), Digits);
         if((sl - sell_entry) >= stop_level && (sell_entry - tp) >= stop_level)
           {
            double lot_size = CalculateLotSize(strat.risk_weight, sell_entry, sl);
            if(AccountFreeMarginCheck(Symbol(), OP_SELL, lot_size) > 0 && GetLastError() != 134)
              {
               int res = OrderSend(Symbol(), OP_SELLSTOP, lot_size, sell_entry, InpSlippagePoints, sl, tp, InpTradeComment, magic, 0, clrTomato);
               if(res < 0) Print("OrderSend SellStop Error (S", strat.id, "): ", GetLastError());
              }
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Random Point Offset in [-InpRandomMaxPoints, +InpRandomMaxPoints]|
//+------------------------------------------------------------------+
int GetRandomPointOffset()
  {
   int span = InpRandomMaxPoints * 2 + 1;
   return (MathRand() % span) - InpRandomMaxPoints;
  }

//+------------------------------------------------------------------+
//| Count Total Open Market Positions Across All 9 EA Strategies     |
//+------------------------------------------------------------------+
int CountTotalEAOpenPositions()
  {
   int cnt = 0;
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
        {
         int magic = OrderMagicNumber();
         if(OrderSymbol() == Symbol() && magic >= InpMagicNumber + 1 && magic <= InpMagicNumber + 9 && OrderType() <= OP_SELL)
            cnt++;
        }
     }
   return cnt;
  }

//+------------------------------------------------------------------+
//| Prevent Stacking Same-Side Orders at Nearly Identical Prices     |
//+------------------------------------------------------------------+
bool HasNearbyOrder(int dir, double target_price)
  {
   if(InpMinOrderSpacingPct <= 0.0)
      return false;

   double min_gap = target_price * (InpMinOrderSpacingPct / 100.0);
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      int magic = OrderMagicNumber();
      if(OrderSymbol() != Symbol() || magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;

      int t = OrderType();
      bool same_side = (dir == OP_BUY && (t == OP_BUY || t == OP_BUYSTOP)) ||
                       (dir == OP_SELL && (t == OP_SELL || t == OP_SELLSTOP));
      if(same_side && MathAbs(OrderOpenPrice() - target_price) < min_gap)
         return true;
     }
   return false;
  }

//+------------------------------------------------------------------+
//| Last Closed Order Time for Strategy Magic                        |
//+------------------------------------------------------------------+
datetime GetLastCloseTimeForMagic(int magic)
  {
   datetime latest = 0;
   int total = OrdersHistoryTotal();
   int scan_start = MathMax(0, total - 40);
   for(int i = total - 1; i >= scan_start; i--)
     {
      if(OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
        {
         if(OrderSymbol() == Symbol() && OrderMagicNumber() == magic && OrderType() <= OP_SELL)
           {
            if(OrderCloseTime() > latest)
               latest = OrderCloseTime();
           }
        }
     }
   return latest;
  }

//+------------------------------------------------------------------+
//| Cached Fractal Swing Lookup (Per-Bar Memoization)                |
//+------------------------------------------------------------------+
bool GetCachedFractalSwing(int idx, ENUM_TIMEFRAMES tf, int left, int right, double &out_high, double &out_low)
  {
   datetime cur_bar = iTime(Symbol(), tf, 0);
   if(cur_bar > 0 && m_runtime[idx].last_bar_time == cur_bar)
     {
      out_high = m_runtime[idx].cached_swing_high;
      out_low  = m_runtime[idx].cached_swing_low;
      return m_runtime[idx].cached_valid;
     }

   bool ok = FindFractalSwing(tf, left, right, out_high, out_low);
   m_runtime[idx].last_bar_time     = cur_bar;
   m_runtime[idx].cached_swing_high = out_high;
   m_runtime[idx].cached_swing_low  = out_low;
   m_runtime[idx].cached_valid      = ok;
   return ok;
  }

//+------------------------------------------------------------------+
//| Multi-Bar Scan Fractal Swing Detection Engine (MT4)              |
//+------------------------------------------------------------------+
bool FindFractalSwing(ENUM_TIMEFRAMES tf, int left, int right, double &out_high, double &out_low)
  {
   int search_bars = MathMin(InpFractalMaxSearch, iBars(Symbol(), tf));
   if(search_bars < left + right + 5)
      return false;

   out_high = 0.0;
   out_low = 0.0;

   // Scan Swing High
   for(int c = right + 1; c < search_bars - left; c++)
     {
      bool is_high = true;
      double candidate_high = iHigh(Symbol(), tf, c);

      for(int l = 1; l <= left; l++)
        {
         if(iHigh(Symbol(), tf, c + l) >= candidate_high) { is_high = false; break; }
        }
      if(is_high)
        {
         for(int r = 1; r <= right; r++)
           {
            if(iHigh(Symbol(), tf, c - r) >= candidate_high) { is_high = false; break; }
           }
        }
      if(is_high)
        {
         out_high = candidate_high;
         break;
        }
     }

   // Scan Swing Low
   for(int c = right + 1; c < search_bars - left; c++)
     {
      bool is_low = true;
      double candidate_low = iLow(Symbol(), tf, c);

      for(int l = 1; l <= left; l++)
        {
         if(iLow(Symbol(), tf, c + l) <= candidate_low) { is_low = false; break; }
        }
      if(is_low)
        {
         for(int r = 1; r <= right; r++)
           {
            if(iLow(Symbol(), tf, c - r) <= candidate_low) { is_low = false; break; }
           }
        }
      if(is_low)
        {
         out_low = candidate_low;
         break;
        }
     }

   return (out_high > 0.0 || out_low > 0.0);
  }

//+------------------------------------------------------------------+
//| Manage Open Positions (Breakeven, Trailing, Salvage)              |
//+------------------------------------------------------------------+
void ManageOpenPositions()
  {
   double stop_level = MathMax((double)MarketInfo(Symbol(), MODE_STOPLEVEL), 1.0) * Point;
   double freeze_level = (double)MarketInfo(Symbol(), MODE_FREEZELEVEL) * Point;
   double min_dist = MathMax(stop_level, freeze_level);

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;

      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;

      int strat_index = (magic - InpMagicNumber) - 1;
      SubStrategyConfig strat = m_strategies[strat_index];
      int type = OrderType();
      if(type > OP_SELL)
         continue;

      RefreshRates();
      double open_price = OrderOpenPrice();
      double current_sl = NormalizeDouble(OrderStopLoss(), Digits);
      double current_tp = NormalizeDouble(OrderTakeProfit(), Digits);

      if(type == OP_BUY)
        {
         double profit_pct = ((Bid - open_price) / open_price) * 100.0;
         double loss_pct   = -profit_pct;

         if(loss_pct >= strat.salvage_trigger_pct)
           {
            double new_tp = NormalizeDouble(open_price * (1.0 + (strat.salvage_target_pct / 100.0)), Digits);
            if(new_tp > Bid + min_dist && MathAbs(current_tp - new_tp) >= Point * 10)
              {
               if(!OrderModify(OrderTicket(), open_price, current_sl, new_tp, 0, clrGold))
                  Print("OrderModify Salvage Buy Error #", OrderTicket(), ": ", GetLastError());
              }
           }
         else if(profit_pct >= strat.trailing_trigger_pct)
           {
            double max_sl = NormalizeDouble(open_price * (1.0 + (strat.max_trailing_pct / 100.0)), Digits);
            double new_sl = NormalizeDouble(Bid * (1.0 - (strat.trailing_dist_pct / 100.0)), Digits);
            if(new_sl > max_sl) new_sl = max_sl;

            if(new_sl <= Bid - min_dist && (current_sl == 0.0 || new_sl >= current_sl + Point))
              {
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrLimeGreen))
                  Print("OrderModify Trailing Buy Error #", OrderTicket(), ": ", GetLastError());
              }
           }
         else if(profit_pct >= strat.breakeven_trigger_pct)
           {
            double new_sl = NormalizeDouble(open_price * (1.0 + (strat.breakeven_lock_pct / 100.0)), Digits);
            if(new_sl <= Bid - min_dist && (current_sl == 0.0 || new_sl >= current_sl + Point))
              {
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrDodgerBlue))
                  Print("OrderModify BE Buy Error #", OrderTicket(), ": ", GetLastError());
              }
           }
        }
      else if(type == OP_SELL)
        {
         double profit_pct = ((open_price - Ask) / open_price) * 100.0;
         double loss_pct   = -profit_pct;

         if(loss_pct >= strat.salvage_trigger_pct)
           {
            double new_tp = NormalizeDouble(open_price * (1.0 - (strat.salvage_target_pct / 100.0)), Digits);
            if(new_tp < Ask - min_dist && new_tp > 0 && MathAbs(current_tp - new_tp) >= Point * 10)
              {
               if(!OrderModify(OrderTicket(), open_price, current_sl, new_tp, 0, clrGold))
                  Print("OrderModify Salvage Sell Error #", OrderTicket(), ": ", GetLastError());
              }
           }
         else if(profit_pct >= strat.trailing_trigger_pct)
           {
            double min_sl = NormalizeDouble(open_price * (1.0 - (strat.max_trailing_pct / 100.0)), Digits);
            double new_sl = NormalizeDouble(Ask * (1.0 + (strat.trailing_dist_pct / 100.0)), Digits);
            if(new_sl < min_sl) new_sl = min_sl;

            if(new_sl >= Ask + min_dist && (current_sl == 0.0 || new_sl <= current_sl - Point))
              {
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrLimeGreen))
                  Print("OrderModify Trailing Sell Error #", OrderTicket(), ": ", GetLastError());
              }
           }
         else if(profit_pct >= strat.breakeven_trigger_pct)
           {
            double new_sl = NormalizeDouble(open_price * (1.0 - (strat.breakeven_lock_pct / 100.0)), Digits);
            if(new_sl >= Ask + min_dist && (current_sl == 0.0 || new_sl <= current_sl - Point))
              {
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrDodgerBlue))
                  Print("OrderModify BE Sell Error #", OrderTicket(), ": ", GetLastError());
              }
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Clean Expired Pending Orders                                     |
//+------------------------------------------------------------------+
void CleanExpiredPendingOrders()
  {
   datetime now = TimeCurrent();
   double expiry_seconds = InpPendingExpiryHours * 3600.0;

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;

      int magic = OrderMagicNumber();
      if(magic >= InpMagicNumber + 1 && magic <= InpMagicNumber + 9)
        {
         if(OrderType() > OP_SELL && (now - OrderOpenTime() >= expiry_seconds))
           {
            if(!OrderDelete(OrderTicket()))
               Print("OrderDelete Expired Pending Error #", OrderTicket(), ": ", GetLastError());
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Compound Ladder: balance at level N must reach base * 2^N        |
//+------------------------------------------------------------------+
double CompoundThreshold(int level, double base)
  {
   double thr = base;
   for(int i = 0; i < level; i++)
      thr = thr * 2.0;
   return thr;
  }

//+------------------------------------------------------------------+
//| Which ladder level does this balance qualify for?                 |
//+------------------------------------------------------------------+
int CompoundLevelForBalance(double balance, double base)
  {
   if(base <= 0.0)
      return 0;
   int    level = 0;
   double thr   = base;
   while(level < 30 && balance >= thr * 2.0)
     {
      thr = thr * 2.0;
      level++;
     }
   return level;
  }

//+------------------------------------------------------------------+
//| Lot for the current ladder level                                  |
//+------------------------------------------------------------------+
double CompoundLotForLevel(int level)
  {
   if(level < 0) level = 0;
   return InpCompoundBaseLot + InpCompoundStepLot * (double)level;
  }

//+------------------------------------------------------------------+
//| Effective lot right now (used by the panel and the report)        |
//+------------------------------------------------------------------+
double CurrentCompoundLot()
  {
   if(InpLotSizingMethod != LOT_COMPOUND)
      return InpFixedLotSize;
   double base = (m_comp_base > 0.0) ? m_comp_base : AccountBalance();
   int    lvl  = m_comp_level;
   if(lvl <= 0)
      lvl = CompoundLevelForBalance(AccountBalance(), base);
   return CompoundLotForLevel(lvl);
  }

//+------------------------------------------------------------------+
//| Initialise the ladder (base balance + saved level)                |
//+------------------------------------------------------------------+
void InitCompoundLadder()
  {
   m_comp_base  = 0.0;
   m_comp_level = 0;
   if(InpLotSizingMethod != LOT_COMPOUND)
      return;

   double bal = AccountBalance();

   if(InpCompoundStartBalance > 0.0)
      m_comp_base = InpCompoundStartBalance;
   else if(InpCompoundPersist && GlobalVariableCheck(m_gv_prefix + "COMP_BASE"))
      m_comp_base = GlobalVariableGet(m_gv_prefix + "COMP_BASE");
   if(m_comp_base <= 0.0)
      m_comp_base = bal;

   if(InpCompoundPersist && GlobalVariableCheck(m_gv_prefix + "COMP_LVL"))
     {
      int saved = (int)GlobalVariableGet(m_gv_prefix + "COMP_LVL");
      int calc  = CompoundLevelForBalance(bal, m_comp_base);
      m_comp_level = (saved > calc) ? saved : calc;
     }
   else
      m_comp_level = CompoundLevelForBalance(bal, m_comp_base);

   if(InpCompoundPersist && !IsOptimization())
     {
      GlobalVariableSet(m_gv_prefix + "COMP_BASE", m_comp_base);
      GlobalVariableSet(m_gv_prefix + "COMP_LVL", (double)m_comp_level);
     }

   if(!IsOptimization())
      Print("Gold X9 compound ladder: base=", DoubleToString(m_comp_base, 2),
            " level=", m_comp_level, " lot=", DoubleToString(CompoundLotForLevel(m_comp_level), 2),
            " next step at=", DoubleToString(CompoundThreshold(m_comp_level + 1, m_comp_base), 2));
  }

//+------------------------------------------------------------------+
//| Step the ladder up on a doubling, down on a buffered retreat      |
//+------------------------------------------------------------------+
void UpdateCompoundLadder()
  {
   if(InpLotSizingMethod != LOT_COMPOUND)
      return;
   if(m_comp_base <= 0.0)
     {
      InitCompoundLadder();
      return;
     }

   double bal = AccountBalance();
   int    raw = CompoundLevelForBalance(bal, m_comp_base);

   if(raw > m_comp_level)
     {
      int old_level = m_comp_level;
      m_comp_level  = raw;
      if(!IsOptimization())
         Print("Gold X9 compound ladder: STEP UP L", old_level, " -> L", m_comp_level,
               "  balance=", DoubleToString(bal, 2),
               "  lot=", DoubleToString(CompoundLotForLevel(m_comp_level), 2));
      if(InpCompoundPersist && !IsOptimization())
         GlobalVariableSet(m_gv_prefix + "COMP_LVL", (double)m_comp_level);
     }
   else if(raw < m_comp_level)
     {
      double thr   = CompoundThreshold(m_comp_level, m_comp_base);
      double guard = thr * (1.0 - InpCompoundDownBufferPct / 100.0);
      if(bal <= guard)
        {
         int old_level = m_comp_level;
         m_comp_level  = raw;
         if(!IsOptimization())
            Print("Gold X9 compound ladder: STEP DOWN L", old_level, " -> L", m_comp_level,
                  "  balance=", DoubleToString(bal, 2),
                  "  lot=", DoubleToString(CompoundLotForLevel(m_comp_level), 2));
         if(InpCompoundPersist && !IsOptimization())
            GlobalVariableSet(m_gv_prefix + "COMP_LVL", (double)m_comp_level);
        }
     }
  }

//+------------------------------------------------------------------+
//| Human readable ladder description (panel + report)                |
//+------------------------------------------------------------------+
string CompoundLadderText()
  {
   double base = (m_comp_base > 0.0) ? m_comp_base : InpCompoundStartBalance;
   if(base <= 0.0) base = AccountBalance();
   string t = "";
   for(int i = 0; i <= 4; i++)
     {
      t = t + (i > 0 ? "  |  " : "") + DoubleToString(CompoundThreshold(i, base), 0) + " -> " +
          DoubleToString(CompoundLotForLevel(i), 2);
     }
   return t;
  }

//+------------------------------------------------------------------+
//| Calculate Lot Size (Fixed, Tiered, Scale Factor, True Risk, %)   |
//+------------------------------------------------------------------+
double CalculateLotSize(double weight, double entry_price, double sl_price)
  {
   double lot = InpFixedLotSize;
   double balance = AccountBalance();

   if(InpLotSizingMethod == LOT_TIERED)
     {
      lot = (balance / 10000.0) * (InpTieredLotsValue / 50.0) * weight;
     }
   else if(InpLotSizingMethod == LOT_RISK_FACTOR)
     {
      lot = (balance / 100.0) * (InpRiskScaleFactor / 100.0) * weight;
     }
   else if(InpLotSizingMethod == LOT_COMPOUND)
     {
      double cbase = (m_comp_base > 0.0) ? m_comp_base : InpCompoundStartBalance;
      if(cbase <= 0.0) cbase = balance;
      int clvl = m_comp_level;
      if(clvl <= 0)
         clvl = CompoundLevelForBalance(balance, cbase);
      lot = CompoundLotForLevel(clvl);
     }
   else if(InpLotSizingMethod == LOT_TRUE_RISK_PCT)
     {
      double sl_dist = MathAbs(entry_price - sl_price);
      double tick_size  = MarketInfo(Symbol(), MODE_TICKSIZE);
      double tick_value = MarketInfo(Symbol(), MODE_TICKVALUE);
      if(sl_dist > 0 && tick_size > 0 && tick_value > 0)
        {
         double risk_money = balance * (InpRiskScaleFactor / 100.0) * weight;
         double loss_per_lot = (sl_dist / tick_size) * tick_value;
         if(loss_per_lot > 0)
            lot = risk_money / loss_per_lot;
        }
     }

   double min_lot  = MarketInfo(Symbol(), MODE_MINLOT);
   double max_lot  = MarketInfo(Symbol(), MODE_MAXLOT);
   double lot_step = MarketInfo(Symbol(), MODE_LOTSTEP);
   if(lot_step <= 0) lot_step = 0.01;

   lot = MathFloor(lot / lot_step) * lot_step;
   if(lot < min_lot) lot = min_lot;
   if(lot > max_lot) lot = max_lot;
   if(lot > InpMaxLotCap) lot = InpMaxLotCap;

   int lot_digits = (lot_step >= 1.0) ? 0 : (lot_step >= 0.1 ? 1 : 2);
   return NormalizeDouble(lot, lot_digits);
  }

//+------------------------------------------------------------------+
//| Render Subtle On-Chart Fractal Swing Levels                      |
//+------------------------------------------------------------------+
void RenderSwingLines()
  {
   for(int i = 0; i < 9; i++)
     {
      string h_name = StringFormat("%sS%d_H", SWING_PREFIX, m_strategies[i].id);
      string l_name = StringFormat("%sS%d_L", SWING_PREFIX, m_strategies[i].id);

      if(!m_strategies[i].active || !m_runtime[i].cached_valid)
        {
         ObjectDelete(0, h_name);
         ObjectDelete(0, l_name);
         continue;
        }

      if(m_runtime[i].cached_swing_high > 0)
         DrawSwingHLine(h_name, m_runtime[i].cached_swing_high, C'127,178,217', StringFormat("S%d High", m_strategies[i].id));
      else
         ObjectDelete(0, h_name);

      if(m_runtime[i].cached_swing_low > 0)
         DrawSwingHLine(l_name, m_runtime[i].cached_swing_low, C'255,59,92', StringFormat("S%d Low", m_strategies[i].id));
      else
         ObjectDelete(0, l_name);
     }
  }

void DrawSwingHLine(string name, double price, color clr, string tooltip)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_HLINE, 0, 0, price);
      ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, name, OBJPROP_BACK, true);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
     }
   ObjectSetDouble(0, name, OBJPROP_PRICE, price);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetString(0, name, OBJPROP_TOOLTIP, tooltip);
  }

//+------------------------------------------------------------------+
//| Collect every order of strategy idx: market first, then pending  |
//+------------------------------------------------------------------+
void CollectStrategyOrders(int idx)
  {
   g_ord_n = 0;
   if(idx < 0 || idx > 8) return;
   if(!m_strategies[idx].active) return;

   int magic = InpMagicNumber + m_strategies[idx].id;

   for(int pass = 0; pass < 2; pass++)
     {
      for(int i = 0; i < OrdersTotal(); i++)
        {
         if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
         if(OrderSymbol() != Symbol() || OrderMagicNumber() != magic) continue;

         int    t      = OrderType();
         bool   market = (t <= OP_SELL);
         if(pass == 0 && !market) continue;
         if(pass == 1 &&  market) continue;
         if(g_ord_n >= 4) continue;

         double op = OrderOpenPrice();
         double sl = OrderStopLoss();
         double tp = OrderTakeProfit();

         g_ord_side[g_ord_n]   = (t == OP_BUY || t == OP_BUYLIMIT || t == OP_BUYSTOP) ? "BUY" : "SELL";
         g_ord_entry[g_ord_n]  = op;
         g_ord_sl[g_ord_n]     = sl;
         g_ord_tp[g_ord_n]     = tp;
         g_ord_market[g_ord_n] = market;
         g_ord_pl[g_ord_n]     = market ? (OrderProfit() + OrderSwap() + OrderCommission()) : 0.0;

         g_ord_trail[g_ord_n]  = false;
         if(market && sl > 0.0)
           {
            if(t == OP_BUY  && sl > op + Point * 0.5) g_ord_trail[g_ord_n] = true;
            if(t == OP_SELL && sl < op - Point * 0.5) g_ord_trail[g_ord_n] = true;
           }
         g_ord_n++;
        }
     }
  }

//--- price text for a tile line
string TilePx(double v)
  {
   if(v <= 0.0) return "---";
   return DoubleToString(v, 2);
  }

//+------------------------------------------------------------------+
//| Shared panel layout (HUD / EQ / PA end on ONE line)              |
//+------------------------------------------------------------------+


//--- recompute the layout whenever the chart area really changed

//--- clock tint by trading session (server time)
color SessionClockColor()
  {
   MqlDateTime t;
   TimeToStruct(TimeCurrent(), t);
   if(t.hour >= 0  && t.hour < 7)  return(C'127,178,217');
   if(t.hour >= 7  && t.hour < 12) return(C'127,178,217');
   if(t.hour >= 12 && t.hour < 16) return(C'255,184,0');
   if(t.hour >= 16 && t.hour < 21) return(C'168,212,240');
   return(C'126,139,163');
  }

//--- money currently locked in by the trailing stop of one strategy
double GetStrategyTrailUSD(int idx)
  {
   int magic = (int)InpMagicNumber + m_strategies[idx].id;
   double tv = MarketInfo(Symbol(), MODE_TICKVALUE);
   double ts = MarketInfo(Symbol(), MODE_TICKSIZE);
   if(ts <= 0.0) return(0.0);
   double total = 0.0;
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol() || OrderMagicNumber() != magic) continue;
      int type = OrderType();
      if(type > OP_SELL) continue;
      double sl = OrderStopLoss();
      if(sl <= 0.0) continue;
      double dist = (type == OP_BUY) ? (Bid - sl) : (sl - Ask);
      if(dist <= 0.0) continue;
      total += dist / ts * tv * OrderLots();
     }
   return(total);
  }

//--- trading session label for the settings block
string X9SessionName()
  {
   MqlDateTime t;
   TimeToStruct(TimeCurrent(), t);
   if(t.hour >= 0  && t.hour < 7)  return("ASIA  00:00-07:00");
   if(t.hour >= 7  && t.hour < 12) return("LONDON  07:00-12:00");
   if(t.hour >= 12 && t.hour < 16) return("OVERLAP  12:00-16:00");
   if(t.hour >= 16 && t.hour < 21) return("NEW YORK  16:00-21:00");
   return("CLOSED  QUIET HOURS");
  }

//+------------------------------------------------------------------+
//| Timeframe short label (M1 .. MN1)                                |
//+------------------------------------------------------------------+
string X9PeriodLabel()
  {
   switch(Period())
     {
      case PERIOD_M1:  return "M1";
      case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN";
     }
   return "TF";
  }

//+------------------------------------------------------------------+
//| Build Equity Curve Strictly from Closed EA Trades                |
//+------------------------------------------------------------------+
void SeedEquityHistory()
  {
   m_eq_count         = 0;
   m_eq_closed_trades = 0;

   datetime close_times[];
   double   trade_nets[];
   int      closed_cnt = 0;
   double   total_closed_net = 0.0;

   int hist_total = OrdersHistoryTotal();
   m_last_history_total = hist_total;

   for(int i = 0; i < hist_total; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      double net = OrderProfit() + OrderSwap() + OrderCommission();
      ArrayResize(close_times, closed_cnt + 1);
      ArrayResize(trade_nets,  closed_cnt + 1);
      close_times[closed_cnt] = OrderCloseTime();
      trade_nets[closed_cnt]  = net;
      total_closed_net += net;
      closed_cnt++;
     }

   //--- Sort chronologically by close time (insertion sort)
   for(int s = 1; s < closed_cnt; s++)
     {
      datetime kt = close_times[s];
      double   kn = trade_nets[s];
      int      p  = s - 1;
      while(p >= 0 && close_times[p] > kt)
        {
         close_times[p + 1] = close_times[p];
         trade_nets[p + 1]  = trade_nets[p];
         p--;
        }
      close_times[p + 1] = kt;
      trade_nets[p + 1]  = kn;
     }

   double cur_bal   = AccountBalance();
   double start_bal = cur_bal - total_closed_net;
   if(start_bal <= 0.0)
      start_bal = cur_bal;
   m_eq_start_balance = start_bal;
   m_eq_closed_trades = closed_cnt;

   datetime t0 = (closed_cnt > 0) ? (close_times[0] - 60) : TimeCurrent();
   AppendEquityPoint(t0, start_bal, start_bal, start_bal);

   int max_hist_pts   = EQ_MAX_POINTS - 2;
   double running_bal = start_bal;
   double running_hwm = start_bal;

   if(closed_cnt <= max_hist_pts)
     {
      for(int k = 0; k < closed_cnt; k++)
        {
         running_bal += trade_nets[k];
         if(running_bal > running_hwm)
            running_hwm = running_bal;
         AppendEquityPoint(close_times[k], running_bal, running_bal, running_hwm);
        }
     }
   else
     {
      double step  = (double)closed_cnt / (double)max_hist_pts;
      int next_idx = 0;
      for(int k = 0; k < closed_cnt; k++)
        {
         running_bal += trade_nets[k];
         if(running_bal > running_hwm)
            running_hwm = running_bal;
         if(k >= (int)MathFloor(next_idx * step) || k == closed_cnt - 1)
           {
            AppendEquityPoint(close_times[k], running_bal, running_bal, running_hwm);
            next_idx++;
           }
        }
     }

   m_eq_dirty = true;
  }

//+------------------------------------------------------------------+
//| Append Point to Ring Buffer (Shifts Left When Full)              |
//+------------------------------------------------------------------+
void AppendEquityPoint(datetime pt_time, double pt_bal, double pt_eq, double pt_hwm)
  {
   if(m_eq_count >= EQ_MAX_POINTS)
     {
      for(int i = 1; i < EQ_MAX_POINTS; i++)
         m_eq_points[i - 1] = m_eq_points[i];
      m_eq_count = EQ_MAX_POINTS - 1;
     }
   m_eq_points[m_eq_count].time    = pt_time;
   m_eq_points[m_eq_count].balance = pt_bal;
   m_eq_points[m_eq_count].equity  = pt_eq;
   m_eq_points[m_eq_count].hwm     = pt_hwm;
   m_eq_count++;
  }

//+------------------------------------------------------------------+
//| Detect Closed Trade Events & Sync Curve (Zero Tick/Float Noise)  |
//+------------------------------------------------------------------+
bool SyncClosedTradeEquityCurve(bool force)
  {
   int cur_hist = OrdersHistoryTotal();
   if(!force && cur_hist == m_last_history_total)
      return false;

   int prev_closed = m_eq_closed_trades;
   SeedEquityHistory();
   return (force || m_eq_closed_trades != prev_closed);
  }

//+------------------------------------------------------------------+
string FormatCompactMoney(double val)
  {
   double av = MathAbs(val);
   string sign = (val < 0.0) ? "-" : "";
   if(av >= 1000000.0)
      return StringFormat("%s$%.2fM", sign, av / 1000000.0);
   if(av >= 1000.0)
      return StringFormat("%s$%.1fk", sign, av / 1000.0);
   return StringFormat("%s$%.0f", sign, av);
  }

//+------------------------------------------------------------------+
//| Helper: All-Time Closed Stats (Profit Factor & Win Rate)         |
//+------------------------------------------------------------------+
void GetAllTimeStats(double &out_gp, double &out_gl, int &out_wins, int &out_losses)
  {
   out_gp = 0.0;
   out_gl = 0.0;
   out_wins = 0;
   out_losses = 0;

   int total = OrdersHistoryTotal();
   for(int i = total - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      double net = OrderProfit() + OrderSwap() + OrderCommission();
      if(net >= 0.0)
        {
         out_gp += net;
         out_wins++;
        }
      else
        {
         out_gl += MathAbs(net);
         out_losses++;
        }
     }
  }

//+------------------------------------------------------------------+
//| Helper: Today's Realized P/L and Win/Loss for EA Magic Range     |
//+------------------------------------------------------------------+
void GetTodayStats(double &out_profit, int &out_wins, int &out_losses)
  {
   out_profit = 0.0;
   out_wins = 0;
   out_losses = 0;
   datetime day_start = iTime(Symbol(), PERIOD_D1, 0);

   int total = OrdersHistoryTotal();
   for(int i = total - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderCloseTime() < day_start)
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      double net = OrderProfit() + OrderSwap() + OrderCommission();
      out_profit += net;
      if(net >= 0.0) out_wins++;
      else out_losses++;
     }
  }

//+------------------------------------------------------------------+
//| Helper: Get Live Status & Floating P/L for Strategy i            |
//+------------------------------------------------------------------+
void GetStrategyLiveStatus(int idx, string &out_label, color &out_clr, double &out_pl)
  {
   out_pl = 0.0;
   if(!m_strategies[idx].active)
     {
      out_label = "OFF";
      out_clr   = CLR_MUTED;
      return;
     }

   int magic = InpMagicNumber + m_strategies[idx].id;
   int pend_cnt = 0;
   bool has_pos = false;

   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol() || OrderMagicNumber() != magic)
         continue;

      int type = OrderType();
      if(type <= OP_SELL)
        {
         has_pos = true;
         out_pl += OrderProfit() + OrderSwap() + OrderCommission();
         double open_p = OrderOpenPrice();
         double profit_pct = (type == OP_BUY) ? ((Bid - open_p) / open_p) * 100.0 : ((open_p - Ask) / open_p) * 100.0;

         if(-profit_pct >= m_strategies[idx].salvage_trigger_pct)
           { out_label = "SALV"; out_clr = CLR_ORANGE; }
         else if(profit_pct >= m_strategies[idx].trailing_trigger_pct)
           { out_label = "TRAIL"; out_clr = CLR_LIME; }
         else if(profit_pct >= m_strategies[idx].breakeven_trigger_pct)
           { out_label = "BE"; out_clr = CLR_CYAN; }
         else if(type == OP_BUY)
           { out_label = "BUY"; out_clr = CLR_POSITIVE; }
         else
           { out_label = "SELL"; out_clr = CLR_NEGATIVE; }
        }
      else
        {
         pend_cnt++;
        }
     }

   if(!has_pos)
     {
      if(pend_cnt > 0)
        {
         out_label = StringFormat("PEND(%d)", pend_cnt);
         out_clr   = CLR_WARNING;
        }
      else
        {
         out_label = "WAIT";
         out_clr   = InpPanelMutedColor;
        }
     }
  }

//+------------------------------------------------------------------+
//| Build Daily Profit Aggregates from Closed EA Trades              |
//+------------------------------------------------------------------+
void BuildDailyProfitStats(bool force)
  {
   int      hist_total = OrdersHistoryTotal();
   datetime day0       = iTime(Symbol(), PERIOD_D1, 0);

   if(!force && m_pa_built && hist_total == m_pa_last_hist && day0 == m_pa_last_day)
      return;
   m_pa_last_hist = hist_total;
   m_pa_last_day  = day0;
   m_pa_built     = true;

   m_pa_day_count      = 0;
   m_pa_total_lots     = 0.0;
   m_pa_total_profit   = 0.0;
   m_pa_total_gain_pct = 0.0;
   m_pa_total_wins     = 0;
   m_pa_total_losses   = 0;
   ArrayResize(m_pa_days, 0);

   if(hist_total <= 0)
      return;

   datetime ctimes[];
   double   nets[];
   double   lots_arr[];
   int      dayids[];
   int      n = 0;
   double   net_all = 0.0;

   for(int i = 0; i < hist_total; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      datetime ct = OrderCloseTime();
      if(ct <= 0)
         ct = OrderOpenTime();
      if(ct <= 0)
         continue;

      MqlDateTime td;
      TimeToStruct(ct, td);

      ArrayResize(ctimes,   n + 1);
      ArrayResize(nets,     n + 1);
      ArrayResize(lots_arr, n + 1);
      ArrayResize(dayids,   n + 1);

      ctimes[n]   = ct;
      nets[n]     = OrderProfit() + OrderSwap() + OrderCommission();
      lots_arr[n] = OrderLots();
      dayids[n]   = td.year * 10000 + td.mon * 100 + td.day;
      net_all    += nets[n];
      n++;
     }

   if(n <= 0)
      return;

   for(int s = 1; s < n; s++)
     {
      datetime kt = ctimes[s];
      double   kn = nets[s];
      double   kl = lots_arr[s];
      int      kd = dayids[s];
      int      p  = s - 1;
      while(p >= 0 && ctimes[p] > kt)
        {
         ctimes[p + 1]   = ctimes[p];
         nets[p + 1]     = nets[p];
         lots_arr[p + 1] = lots_arr[p];
         dayids[p + 1]   = dayids[p];
         p--;
        }
      ctimes[p + 1]   = kt;
      nets[p + 1]     = kn;
      lots_arr[p + 1] = kl;
      dayids[p + 1]   = kd;
     }

   double running = AccountBalance() - net_all;
   double opening = (running > 0.0) ? running : AccountBalance();

   for(int k = 0; k < n; k++)
     {
      int idx = -1;
      for(int d = 0; d < m_pa_day_count; d++)
        {
         if(m_pa_days[d].day_id == dayids[k])
           {
            idx = d;
            break;
           }
        }

      if(idx < 0)
        {
         ArrayResize(m_pa_days, m_pa_day_count + 1);
         idx = m_pa_day_count;
         m_pa_days[idx].day_id        = dayids[k];
         m_pa_days[idx].lots          = 0.0;
         m_pa_days[idx].profit        = 0.0;
         m_pa_days[idx].gain_pct      = 0.0;
         m_pa_days[idx].start_balance = running;
         m_pa_days[idx].trades        = 0;
         m_pa_days[idx].wins          = 0;
         m_pa_days[idx].losses        = 0;
         m_pa_days[idx].win_rate      = 0.0;
         m_pa_day_count++;
        }

      m_pa_days[idx].lots   += lots_arr[k];
      m_pa_days[idx].profit += nets[k];
      m_pa_days[idx].trades++;
      if(nets[k] > 0.0)
         m_pa_days[idx].wins++;
      else
         if(nets[k] < 0.0)
            m_pa_days[idx].losses++;

      running += nets[k];
     }

   for(int r = 0; r < m_pa_day_count; r++)
     {
      int trades = m_pa_days[r].trades;
      m_pa_days[r].win_rate = (trades > 0) ? (100.0 * (double)m_pa_days[r].wins / (double)trades) : 0.0;
      m_pa_days[r].gain_pct = (m_pa_days[r].start_balance > 0.0)
                              ? (m_pa_days[r].profit / m_pa_days[r].start_balance) * 100.0
                              : 0.0;

      m_pa_total_lots   += m_pa_days[r].lots;
      m_pa_total_profit += m_pa_days[r].profit;
      m_pa_total_wins   += m_pa_days[r].wins;
      m_pa_total_losses += m_pa_days[r].losses;
     }

   m_pa_total_gain_pct = (opening > 0.0) ? (m_pa_total_profit / opening) * 100.0 : 0.0;

   for(int a = 0; a < m_pa_day_count / 2; a++)
     {
      int b = m_pa_day_count - 1 - a;
      int    tmp_id  = m_pa_days[a].day_id;
      int    tmp_tr  = m_pa_days[a].trades;
      double tmp_lt  = m_pa_days[a].lots;
      double tmp_pf  = m_pa_days[a].profit;
      double tmp_gp  = m_pa_days[a].gain_pct;
      double tmp_sb  = m_pa_days[a].start_balance;
      int    tmp_w   = m_pa_days[a].wins;
      int    tmp_l   = m_pa_days[a].losses;
      double tmp_wr  = m_pa_days[a].win_rate;

      m_pa_days[a].day_id        = m_pa_days[b].day_id;
      m_pa_days[a].trades        = m_pa_days[b].trades;
      m_pa_days[a].lots          = m_pa_days[b].lots;
      m_pa_days[a].profit        = m_pa_days[b].profit;
      m_pa_days[a].gain_pct      = m_pa_days[b].gain_pct;
      m_pa_days[a].start_balance = m_pa_days[b].start_balance;
      m_pa_days[a].wins          = m_pa_days[b].wins;
      m_pa_days[a].losses        = m_pa_days[b].losses;
      m_pa_days[a].win_rate      = m_pa_days[b].win_rate;

      m_pa_days[b].day_id        = tmp_id;
      m_pa_days[b].trades        = tmp_tr;
      m_pa_days[b].lots          = tmp_lt;
      m_pa_days[b].profit        = tmp_pf;
      m_pa_days[b].gain_pct      = tmp_gp;
      m_pa_days[b].start_balance = tmp_sb;
      m_pa_days[b].wins          = tmp_w;
      m_pa_days[b].losses        = tmp_l;
      m_pa_days[b].win_rate      = tmp_wr;
     }
  }

//+------------------------------------------------------------------+
//| Format a YYYYMMDD bucket id as YYYY.MM.DD                        |
//+------------------------------------------------------------------+
string PaDateString(int day_id)
  {
   int yyyy = day_id / 10000;
   int mm   = (day_id / 100) % 100;
   int dd   = day_id % 100;
   return StringFormat("%04d.%02d.%02d", yyyy, mm, dd);
  }

//+------------------------------------------------------------------+
//| Signed money label (+$12.34 / -$12.34 / $0.00)                   |
//+------------------------------------------------------------------+
string PaSigned(double v)
  {
   if(v > 0.0000001)  return "+$" + DoubleToString(v, 2);
   if(v < -0.0000001) return "-$" + DoubleToString(MathAbs(v), 2);
   return "$0.00";
  }

//+------------------------------------------------------------------+
//| Reset one period accumulator                                     |
//+------------------------------------------------------------------+
void PeriodStatReset(PeriodStat &s)
  {
   s.trades = 0;  s.wins = 0;   s.losses = 0;
   s.longs  = 0;  s.shorts = 0;
   s.net    = 0.0; s.gp = 0.0;  s.gl = 0.0;
   s.cum    = 0.0; s.peak = 0.0; s.dd = 0.0;
   s.best   = 0.0; s.worst = 0.0; s.lots = 0.0;
  }

//+------------------------------------------------------------------+
//| Fold one closed trade into a period accumulator                  |
//+------------------------------------------------------------------+
void PeriodStatAdd(PeriodStat &s, double net, int type, double lots)
  {
   s.trades++;
   s.lots += lots;
   if(type == OP_BUY)       s.longs++;
   else if(type == OP_SELL) s.shorts++;

   if(net > 0.0)      { s.wins++;   s.gp += net; }
   else if(net < 0.0) { s.losses++; s.gl += MathAbs(net); }

   s.net += net;
   s.cum += net;
   if(s.cum > s.peak) s.peak = s.cum;
   double dd_now = s.peak - s.cum;
   if(dd_now > s.dd) s.dd = dd_now;

   if(net > s.best)  s.best  = net;
   if(net < s.worst) s.worst = net;
  }

//+------------------------------------------------------------------+
//| Profit factor of a period accumulator                            |
//+------------------------------------------------------------------+
double PeriodPF(PeriodStat &s)
  {
   if(s.gl > 0.0000001)
      return s.gp / s.gl;
   return (s.gp > 0.0) ? 99.99 : 0.0;
  }

//+------------------------------------------------------------------+
//| Build TODAY / WEEK / MONTH / TOTAL aggregates from closed trades |
//+------------------------------------------------------------------+
void BuildPeriodStats(bool force)
  {
   int      hist_total = OrdersHistoryTotal();
   datetime day0       = iTime(Symbol(), PERIOD_D1, 0);
   if(day0 <= 0)
      day0 = (datetime)((long)(TimeCurrent() / 86400) * 86400);

   if(!force && m_pp_built && hist_total == m_pp_hist && day0 == m_pp_day)
      return;
   m_pp_hist  = hist_total;
   m_pp_day   = day0;
   m_pp_built = true;

   for(int q = 0; q < PA_PERIODS; q++)
      PeriodStatReset(m_pa_period[q]);

   if(hist_total <= 0)
      return;

   MqlDateTime td;
   TimeToStruct(day0, td);
   int      dow  = td.day_of_week;
   int      back = (dow == 0) ? 6 : (dow - 1);
   datetime wk0  = (datetime)((long)day0 - (long)(back * 86400));
   datetime mo0  = (datetime)((long)day0 - (long)((td.day - 1) * 86400));

   datetime ctimes[];
   double   nets[];
   double   lots_a[];
   int      typs[];
   int      n = 0;

   for(int i = 0; i < hist_total; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      datetime ct = OrderCloseTime();
      if(ct <= 0)
         ct = OrderOpenTime();
      if(ct <= 0)
         continue;

      ArrayResize(ctimes, n + 1);
      ArrayResize(nets,   n + 1);
      ArrayResize(lots_a, n + 1);
      ArrayResize(typs,   n + 1);
      ctimes[n] = ct;
      nets[n]   = OrderProfit() + OrderSwap() + OrderCommission();
      lots_a[n] = OrderLots();
      typs[n]   = OrderType();
      n++;
     }

   if(n <= 0)
      return;

   for(int s2 = 1; s2 < n; s2++)
     {
      datetime kt = ctimes[s2];
      double   kn = nets[s2];
      double   kl = lots_a[s2];
      int      ky = typs[s2];
      int      pp = s2 - 1;
      while(pp >= 0 && ctimes[pp] > kt)
        {
         ctimes[pp + 1] = ctimes[pp];
         nets[pp + 1]   = nets[pp];
         lots_a[pp + 1] = lots_a[pp];
         typs[pp + 1]   = typs[pp];
         pp--;
        }
      ctimes[pp + 1] = kt;
      nets[pp + 1]   = kn;
      lots_a[pp + 1] = kl;
      typs[pp + 1]   = ky;
     }

   for(int k = 0; k < n; k++)
     {
      PeriodStatAdd(m_pa_period[3], nets[k], typs[k], lots_a[k]);
      if(ctimes[k] >= mo0) PeriodStatAdd(m_pa_period[2], nets[k], typs[k], lots_a[k]);
      if(ctimes[k] >= wk0) PeriodStatAdd(m_pa_period[1], nets[k], typs[k], lots_a[k]);
      if(ctimes[k] >= day0)
         PeriodStatAdd(m_pa_period[0], nets[k], typs[k], lots_a[k]);
     }
  }

//+------------------------------------------------------------------+
//| HTML BACKTEST REPORT (native MQL4, offline, self-contained)      |
//+------------------------------------------------------------------+
string RepHex2(int v)
  {
   string digits = "0123456789abcdef";
   if(v < 0) v = 0;
   if(v > 255) v = 255;
   int hi = v / 16;
   int lo = v - hi * 16;
   return StringSubstr(digits, hi, 1) + StringSubstr(digits, lo, 1);
  }

string RepRgb(int r, int g, int b)
  {
   return "#" + RepHex2(r) + RepHex2(g) + RepHex2(b);
  }

string RepMoney(double v)
  {
   if(v < 0.0) return "-$" + DoubleToString(MathAbs(v), 2);
   return "$" + DoubleToString(v, 2);
  }

string RepSignedMoney(double v)
  {
   if(v > 0.0) return "+$" + DoubleToString(v, 2);
   if(v < 0.0) return "-$" + DoubleToString(MathAbs(v), 2);
   return "$0.00";
  }

string RepCls(double v)
  {
   if(v > 0.0000001)  return "pos";
   if(v < -0.0000001) return "neg";
   return "mut";
  }

string RepDowName(int dow)
  {
   if(dow == 0) return "SUN";
   if(dow == 1) return "MON";
   if(dow == 2) return "TUE";
   if(dow == 3) return "WED";
   if(dow == 4) return "THU";
   if(dow == 5) return "FRI";
   return "SAT";
  }

string RepDur(double minutes)
  {
   int m = (int)MathRound(minutes);
   if(m < 60) return IntegerToString(m) + "m";
   int hh = m / 60;
   int mm = m - hh * 60;
   if(hh < 48) return IntegerToString(hh) + "h " + IntegerToString(mm) + "m";
   int dd = hh / 24;
   return IntegerToString(dd) + "d " + IntegerToString(hh - dd * 24) + "h";
  }

string RepHeat(double v, double max_abs)
  {
   double t = (max_abs > 0.0) ? MathMin(1.0, MathAbs(v) / max_abs) : 0.0;
   if(t < 0.08) return "#161d2b";
   int r0 = 22, g0 = 29, b0 = 43;
   int r1, g1, b1;
   if(v >= 0.0) { r1 = 0;   g1 = 235; b1 = 160; }
   else         { r1 = 255; g1 = 46;  b1 = 91;  }
   int r = (int)MathRound((double)r0 + ((double)(r1 - r0)) * t);
   int g = (int)MathRound((double)g0 + ((double)(g1 - g0)) * t);
   int b = (int)MathRound((double)b0 + ((double)(b1 - b0)) * t);
   return RepRgb(r, g, b);
  }

//--- SVG: line / area curve (equity, underwater)
string RepSvgCurve(double &vals[], int w, int h, string stroke, bool area)
  {
   int n = ArraySize(vals);
   if(n < 2)
      return "<div class='mut' style='padding:24px 0'>not enough closed trades</div>";

   double vmin = vals[0], vmax = vals[0];
   for(int i = 1; i < n; i++)
     {
      if(vals[i] < vmin) vmin = vals[i];
      if(vals[i] > vmax) vmax = vals[i];
     }
   double span = vmax - vmin;
   if(span <= 0.0) span = 1.0;

   int pad = 8;
   string pts = "";
   for(int i = 0; i < n; i++)
     {
      int x = pad + (int)MathRound(((double)i / (double)(n - 1)) * (double)(w - 2 * pad));
      int y = pad + (int)MathRound((1.0 - (vals[i] - vmin) / span) * (double)(h - 2 * pad));
      pts += StringFormat("%d,%d ", x, y);
     }

   string s = "<svg viewBox='0 0 " + IntegerToString(w) + " " + IntegerToString(h) +
              "' width='100%' height='" + IntegerToString(h) +
              "' preserveAspectRatio='none' xmlns='http://www.w3.org/2000/svg'>";
   if(area)
      s += "<polygon fill='" + stroke + "' fill-opacity='0.13' stroke='none' points='" +
           IntegerToString(pad) + "," + IntegerToString(h - pad) + " " + pts +
           IntegerToString(w - pad) + "," + IntegerToString(h - pad) + "'/>";
   s += "<polyline fill='none' stroke='" + stroke + "' stroke-width='2' stroke-linejoin='round' stroke-linecap='round' points='" + pts + "'/>";
   s += "</svg>";
   return s;
  }

//--- SVG: horizontal bars
string RepSvgBars(string &labels[], double &vals[], int w, int bar_h)
  {
   int n = ArraySize(vals);
   if(n <= 0)
      return "<div class='mut' style='padding:18px 0'>no data</div>";

   double max_abs = 0.0;
   for(int i = 0; i < n; i++)
     {
      double a = MathAbs(vals[i]);
      if(a > max_abs) max_abs = a;
     }
   if(max_abs <= 0.0) max_abs = 1.0;

   int label_w = 66;
   int val_w   = 94;
   int track_x = label_w;
   int track_w = w - label_w - val_w;
   if(track_w < 80) track_w = 80;

   int h = n * bar_h + 6;
   string s = "<svg viewBox='0 0 " + IntegerToString(w) + " " + IntegerToString(h) +
              "' width='100%' height='" + IntegerToString(h) + "' xmlns='http://www.w3.org/2000/svg'>";

   for(int i = 0; i < n; i++)
     {
      int y  = 3 + i * bar_h;
      int bh = bar_h - 8;
      if(bh < 6) bh = 6;
      string col = (vals[i] >= 0.0) ? "#00eba0" : "#ff2e5b";
      int bw = (int)MathRound((MathAbs(vals[i]) / max_abs) * (double)(track_w - 4));
      if(bw < 1) bw = 1;

      s += "<text x='0' y='" + IntegerToString(y + bh) + "' fill='#919eb4' font-size='11' font-family='Segoe UI'>" + labels[i] + "</text>";
      s += "<rect x='" + IntegerToString(track_x) + "' y='" + IntegerToString(y) + "' width='" + IntegerToString(track_w) + "' height='" + IntegerToString(bh) + "' rx='3' fill='#101623'/>";
      s += "<rect x='" + IntegerToString(track_x) + "' y='" + IntegerToString(y) + "' width='" + IntegerToString(bw) + "' height='" + IntegerToString(bh) + "' rx='3' fill='" + col + "' fill-opacity='0.85'/>";
      s += "<text x='" + IntegerToString(w) + "' y='" + IntegerToString(y + bh) + "' text-anchor='end' fill='" + col + "' font-size='11' font-family='Consolas'>" + RepSignedMoney(vals[i]) + "</text>";
     }

   s += "</svg>";
   return s;
  }

//--- SVG: donut (win-rate circle)
string RepSvgDonut(double pct, string center_txt)
  {
   int    r    = 58;
   double circ = 2.0 * 3.14159265358979 * (double)r;
   double p    = MathMax(0.0, MathMin(100.0, pct));
   double on   = circ * (p / 100.0);
   double off  = circ - on;

   string s = "<svg viewBox='0 0 150 150' width='150' height='150' xmlns='http://www.w3.org/2000/svg'>";
   s += "<circle cx='75' cy='75' r='58' fill='none' stroke='#ff2e5b' stroke-width='15' stroke-opacity='0.30'/>";
   s += "<circle cx='75' cy='75' r='58' fill='none' stroke='#00eba0' stroke-width='15' stroke-dasharray='" +
        DoubleToString(on, 1) + " " + DoubleToString(off, 1) +
        "' transform='rotate(-90 75 75)' stroke-linecap='butt'/>";
   s += "<text x='75' y='72' text-anchor='middle' fill='#e8f0fc' font-size='21' font-weight='700' font-family='Segoe UI'>" + center_txt + "</text>";
   s += "<text x='75' y='90' text-anchor='middle' fill='#919eb4' font-size='10' letter-spacing='1.2' font-family='Segoe UI'>WIN RATE</text>";
   s += "</svg>";
   return s;
  }

//--- File writer (Common\Files first, then local MQL4\Files)
string ReportBaseName()
  {
   string base = InpHtmlReportName + "_" + Symbol();
   StringReplace(base, ".", "_");
   StringReplace(base, ":", "_");
   StringReplace(base, " ", "_");
   return base;
  }

bool RepWriteTo(string fname, string content, bool common_folder)
  {
   int flags = FILE_WRITE|FILE_TXT|FILE_ANSI;
   if(common_folder)
      flags = flags | FILE_COMMON;

   int h = FileOpen(fname, flags);
   if(h == INVALID_HANDLE)
     {
      Print("Gold X9 HTML report: cannot create ", fname,
            (common_folder ? " in Common\\Files" : " in MQL4\\Files"),
            " (error ", GetLastError(), ")");
      return(false);
     }

   int total = StringLen(content);
   int pos   = 0;
   while(pos < total)
     {
      int chunk = 4096;
      if(total - pos < chunk) chunk = total - pos;
      FileWriteString(h, StringSubstr(content, pos, chunk));
      pos += chunk;
     }
   FileClose(h);
   return(true);
  }

bool RepWriteFile(string base_name, string content, bool final_report)
  {
   string fname = base_name + ".html";

   bool ok_local  = RepWriteTo(fname, content, false);
   bool ok_common = RepWriteTo(fname, content, true);

   bool ex_local  = FileIsExist(fname, 0);
   bool ex_common = FileIsExist(fname, FILE_COMMON);

   if(final_report)
     {
      Print("================================================================");
      Print("Gold X9 HTML BACKTEST REPORT WRITTEN: ", fname);
      Print("  1) MQL4\\Files : ", TerminalInfoString(TERMINAL_DATA_PATH), "\\MQL4\\Files\\", fname,
            ok_local ? (ex_local ? "   [OK, verified on disk]" : "   [written, not verifiable]") : "   [BLOCKED by tester sandbox]");
      if(IsTesting() && !ex_local)
         Print("     (the Strategy Tester redirects local writes into <terminal data>\\tester\\Files -");
      if(IsTesting() && !ex_local)
         Print("      use the Common\\Files copy below, or press SAVE HTML on the panel in live mode)");
      Print("  2) Common      : ", TerminalInfoString(TERMINAL_COMMONDATA_PATH), "\\Files\\", fname,
            ok_common ? (ex_common ? "   [OK, verified on disk]" : "   [written, not verifiable]") : "   [WRITE FAILED]");
      Print("MetaTrader menu: File > Open Data Folder > MQL4 > Files");
      Print("Open the .html file with any web browser (works offline).");
      Print("================================================================");
     }
   else
     {
      if(!ex_local && !ex_common)
         Print("Gold X9 HTML snapshot: no file visible yet (local=", ok_local, " common=", ok_common, ")");
     }
   return(ok_local || ok_common);
  }

//+------------------------------------------------------------------+
//| Record every closed EA trade while the test runs                 |
//+------------------------------------------------------------------+
void HarvestClosedTrades(bool force)
  {
   int ht = OrdersHistoryTotal();
   if(!force && ht == m_rep_hist_seen)
      return;

   m_rep_hist_seen = ht;
   m_rep_hist_total = ht;
   m_rep_other_sym = 0;
   m_rep_bad_magic = 0;
   m_rep_pending   = 0;

   for(int i = 0; i < ht; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;

      if(OrderSymbol() != Symbol())
        {
         m_rep_other_sym++;
         continue;
        }
      if(OrderType() > OP_SELL)
        {
         m_rep_pending++;
         continue;
        }
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9)
        {
         m_rep_bad_magic++;
         continue;
        }

      int ticket = OrderTicket();
      bool known = false;
      for(int k = 0; k < m_rep_n; k++)
        {
         if(m_rep_tickets[k] == ticket)
           {
            known = true;
            break;
           }
        }
      if(known)
         continue;

      datetime c = OrderCloseTime();
      if(c <= 0) c = OrderOpenTime();
      if(c <= 0)
         continue;

      int idx = m_rep_n;
      ArrayResize(m_rep_tickets, idx + 1);
      ArrayResize(m_rep_ct,      idx + 1);
      ArrayResize(m_rep_ot,      idx + 1);
      ArrayResize(m_rep_net,     idx + 1);
      ArrayResize(m_rep_lots,    idx + 1);
      ArrayResize(m_rep_dur,     idx + 1);
      ArrayResize(m_rep_type,    idx + 1);
      ArrayResize(m_rep_magic,   idx + 1);

      m_rep_tickets[idx] = ticket;
      m_rep_ct[idx]      = c;
      m_rep_ot[idx]      = OrderOpenTime();
      m_rep_net[idx]     = OrderProfit() + OrderSwap() + OrderCommission();
      m_rep_lots[idx]    = OrderLots();
      m_rep_type[idx]    = OrderType();
      m_rep_magic[idx]   = mg;
      m_rep_dur[idx]     = (double)(c - OrderOpenTime()) / 60.0;
      if(m_rep_dur[idx] < 0.0) m_rep_dur[idx] = 0.0;
      m_rep_n++;
     }
  }

//+------------------------------------------------------------------+
//| Shared magic-number diagnostic (all closed orders on symbol)     |
//+------------------------------------------------------------------+
string BuildMagicDiagnostics()
  {
   int    mags[]; int cnts[]; int mc = 0;
   int ht = OrdersHistoryTotal();

   for(int i = 0; i < ht; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY)) continue;
      if(OrderSymbol() != Symbol())                    continue;
      if(OrderType() > OP_SELL)                        continue;
      int mg = OrderMagicNumber();
      int f = -1;
      for(int k = 0; k < mc; k++)
        {
         if(mags[k] == mg) { f = k; break; }
        }
      if(f < 0)
        {
         ArrayResize(mags, mc + 1);
         ArrayResize(cnts, mc + 1);
         f = mc;
         mags[f] = mg;
         cnts[f] = 0;
         mc++;
        }
      cnts[f]++;
     }
   if(mc <= 0)
      return "<span class='mut'>none</span>";

   for(int a = 0; a < mc - 1; a++)
     {
      int best = a;
      for(int b = a + 1; b < mc; b++)
        {
         if(cnts[b] > cnts[best]) best = b;
        }
      if(best != a)
        {
         int tm = mags[a]; mags[a] = mags[best]; mags[best] = tm;
         int tc = cnts[a]; cnts[a] = cnts[best]; cnts[best] = tc;
        }
     }

   string out = "";
   int limit = (mc < 12) ? mc : 12;
   for(int i = 0; i < limit; i++)
     {
      bool in_range = (mags[i] >= InpMagicNumber + 1 && mags[i] <= InpMagicNumber + 9);
      string col = in_range ? "#00eba0" : "#ffb800";
      out += "<span style='display:inline-block;margin:2px 8px 2px 0;font-size:11px;font-family:Consolas,monospace;color:" + col + "'>" +
             IntegerToString(mags[i]) + ": " + IntegerToString(cnts[i]) + "</span>";
     }
   if(mc > limit)
      out += "<span class='mut' style='font-size:11px'>+" + IntegerToString(mc - limit) + " more</span>";
   return out;
  }

//+------------------------------------------------------------------+
//| Safety snapshot while the tester is still running                |
//+------------------------------------------------------------------+
void MaybeSnapshotReport()
  {
   if(!InpGenerateHtmlReport) return;
   if(!IsTesting())           return;
   if(IsOptimization())       return;
   if(m_rep_n < 1)            return;

   uint now_ms = GetTickCount();
   if(m_rep_snap_ms > 0 && (now_ms - m_rep_snap_ms) < 30000)
      return;
   m_rep_snap_ms = now_ms;

   GenerateBacktestHtmlReport(false);
  }

//--- Guard: write exactly once when the tester finishes
void MaybeWriteBacktestHtmlReport()
  {
   if(!InpGenerateHtmlReport) return;
   if(!IsTesting())           return;
   if(IsOptimization())       return;

   GenerateBacktestHtmlReport(true);
  }

//+------------------------------------------------------------------+
//| Timeframe short label + Frequency label                          |
//+------------------------------------------------------------------+
string TFToString(ENUM_TIMEFRAMES tf)
  {
   switch(tf)
     {
      case PERIOD_M1:  return "M1";
      case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN";
      default:         return "TF";
     }
  }

string FreqToString(ENUM_TRADE_FREQ f)
  {
   switch(f)
     {
      case FREQ_EXTREMELY_LOW: return "XLOW";
      case FREQ_LOW:           return "LOW";
      case FREQ_MODERATE:      return "MOD";
      case FREQ_HIGH:          return "HIGH";
      case FREQ_VERY_HIGH:     return "VHIGH";
      case FREQ_MANUAL:        return "MANUAL";
      default:                 return "?";
     }
  }

//+------------------------------------------------------------------+
//| Build + write the full HTML report                               |
//+------------------------------------------------------------------+
void GenerateBacktestHtmlReport(bool final_report)
  {
   HarvestClosedTrades(true);

   int n = m_rep_n;
   if(n <= 0)
     {
      Print("Gold X9 HTML report: no closed EA trades recorded (history=", OrdersHistoryTotal(),
            " other-symbol=", m_rep_other_sym, " other-magic=", m_rep_bad_magic,
            " pending=", m_rep_pending, ") - report skipped.");
      return;
     }

   double   net[];  double lots[];  datetime ct[];  datetime ot[];
   int      typ[];  int magic[];    double dur[];
   ArrayResize(net, n);  ArrayResize(lots, n);  ArrayResize(ct, n);
   ArrayResize(ot, n);   ArrayResize(typ, n);   ArrayResize(magic, n);  ArrayResize(dur, n);

   for(int i = 0; i < n; i++)
     {
      net[i]   = m_rep_net[i];
      lots[i]  = m_rep_lots[i];
      ct[i]    = m_rep_ct[i];
      ot[i]    = m_rep_ot[i];
      typ[i]   = m_rep_type[i];
      magic[i] = m_rep_magic[i];
      dur[i]   = m_rep_dur[i];
     }

   //--- 2) Chronological index
   int order[];
   ArrayResize(order, n);
   for(int i = 0; i < n; i++) order[i] = i;
   bool is_sorted = true;
   for(int i = 1; i < n; i++)
     {
      if(ct[order[i]] < ct[order[i - 1]])
        {
         is_sorted = false;
         break;
        }
     }
   if(!is_sorted && n <= 8000)
     {
      for(int s = 1; s < n; s++)
        {
         int key_id = order[s];
         int p      = s - 1;
         while(p >= 0 && ct[order[p]] > ct[key_id])
           {
            order[p + 1] = order[p];
            p--;
           }
         order[p + 1] = key_id;
        }
     }

   //--- 3) Core statistics
   double total_net = 0.0, gp = 0.0, gl = 0.0, total_lots = 0.0;
   double dur_sum = 0.0, dur_max = 0.0, best_trade = 0.0, worst_trade = 0.0;
   int wins = 0, losses = 0, be = 0, longs = 0, shorts = 0, lwins = 0, swins = 0;
   int cur_w = 0, cur_l = 0, max_w = 0, max_l = 0;

   double net_by_strat[]; int cnt_by_strat[]; int win_by_strat[];
   double net_by_hour[];  int cnt_by_hour[];
   double net_by_dow[];   int cnt_by_dow[];

   ArrayResize(net_by_strat, 9); ArrayResize(cnt_by_strat, 9); ArrayResize(win_by_strat, 9);
   ArrayResize(net_by_hour, 24); ArrayResize(cnt_by_hour, 24);
   ArrayResize(net_by_dow, 7);   ArrayResize(cnt_by_dow, 7);
   for(int i = 0; i < 9; i++)  { net_by_strat[i] = 0.0; cnt_by_strat[i] = 0; win_by_strat[i] = 0; }
   for(int i = 0; i < 24; i++) { net_by_hour[i]  = 0.0; cnt_by_hour[i]  = 0; }
   for(int i = 0; i < 7; i++)  { net_by_dow[i]   = 0.0; cnt_by_dow[i]   = 0; }

   double eqs[];
   ArrayResize(eqs, n + 1);
   eqs[0] = 0.0;
   double running = 0.0;

   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      double pv = net[id];
      running += pv;
      eqs[k + 1] = running;

      total_net  += pv;
      total_lots += lots[id];
      dur_sum    += dur[id];
      if(dur[id] > dur_max) dur_max = dur[id];
      if(pv > best_trade)   best_trade  = pv;
      if(pv < worst_trade)  worst_trade = pv;

      if(pv > 0.0)      { wins++;   gp += pv;        cur_w++; cur_l = 0; if(cur_w > max_w) max_w = cur_w; }
      else if(pv < 0.0) { losses++; gl += MathAbs(pv); cur_l++; cur_w = 0; if(cur_l > max_l) max_l = cur_l; }
      else              { be++; }

      if(typ[id] == OP_BUY) { longs++; if(pv > 0.0) lwins++; }
      else                  { shorts++; if(pv > 0.0) swins++; }

      int si = magic[id] - InpMagicNumber - 1;
      if(si >= 0 && si < 9)
        {
         net_by_strat[si] += pv;
         cnt_by_strat[si]++;
         if(pv > 0.0) win_by_strat[si]++;
        }

      MqlDateTime td;
      TimeToStruct(ct[id], td);
      if(td.hour >= 0 && td.hour < 24)
        {
         net_by_hour[td.hour] += pv;
         cnt_by_hour[td.hour]++;
        }
      if(td.day_of_week >= 0 && td.day_of_week < 7)
        {
         net_by_dow[td.day_of_week] += pv;
         cnt_by_dow[td.day_of_week]++;
        }
     }

   //--- 4) Equity start / drawdown profile
   double start_bal = AccountBalance() - total_net;
   if(start_bal <= 0.0) start_bal = AccountBalance();
   double final_bal = start_bal + total_net;

   double dd_series[];
   ArrayResize(dd_series, n + 1);
   double peak_eq = start_bal, max_dd = 0.0, max_dd_pct = 0.0;
   for(int k = 0; k <= n; k++)
     {
      double eqv = start_bal + eqs[k];
      if(eqv > peak_eq) peak_eq = eqv;
      double dd = peak_eq - eqv;
      if(dd > max_dd) max_dd = dd;
      double ddp = (peak_eq > 0.0) ? (dd / peak_eq) * 100.0 : 0.0;
      if(ddp > max_dd_pct) max_dd_pct = ddp;
      dd_series[k] = -ddp;
     }

   //--- 5) Monthly aggregation
   int    mkey[]; double mnet[]; int mcnt[]; int mwin[];
   int    mcount = 0;
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      MqlDateTime td;
      TimeToStruct(ct[id], td);
      int key = td.year * 100 + td.mon;
      int found = -1;
      for(int m = 0; m < mcount; m++)
        {
         if(mkey[m] == key) { found = m; break; }
        }
      if(found < 0)
        {
         ArrayResize(mkey, mcount + 1);
         ArrayResize(mnet, mcount + 1);
         ArrayResize(mcnt, mcount + 1);
         ArrayResize(mwin, mcount + 1);
         found = mcount;
         mkey[found] = key; mnet[found] = 0.0; mcnt[found] = 0; mwin[found] = 0;
         mcount++;
        }
      mnet[found] += net[id];
      mcnt[found]++;
      if(net[id] > 0.0) mwin[found]++;
     }
   double month_max = 0.0;
   for(int m = 0; m < mcount; m++)
     {
      if(MathAbs(mnet[m]) > month_max) month_max = MathAbs(mnet[m]);
     }

   //--- 6) Daily aggregates (reuse the Profit Analyser engine)
   BuildDailyProfitStats(true);
   double day_best = 0.0, day_worst = 0.0;
   for(int d = 0; d < m_pa_day_count; d++)
     {
      if(m_pa_days[d].profit > day_best)  day_best  = m_pa_days[d].profit;
      if(m_pa_days[d].profit < day_worst) day_worst = m_pa_days[d].profit;
     }

   //--- 7) Derived ratios
   int    closed     = wins + losses;
   double win_rate   = (closed > 0) ? (100.0 * (double)wins / (double)closed) : 0.0;
   double pf         = (gl > 0.0000001) ? (gp / gl) : ((gp > 0.0) ? 99.99 : 0.0);
   double expectancy = (n > 0) ? (total_net / (double)n) : 0.0;
   double avg_win    = (wins > 0) ? (gp / (double)wins) : 0.0;
   double avg_loss   = (losses > 0) ? (gl / (double)losses) : 0.0;
   double payoff     = (avg_loss > 0.0000001) ? (avg_win / avg_loss) : ((avg_win > 0.0) ? 9.99 : 0.0);
   double recovery   = (max_dd > 0.0000001) ? (total_net / max_dd) : 0.0;
   double net_pct    = (start_bal > 0.0) ? (total_net / start_bal) * 100.0 : 0.0;
   double avg_lots   = (n > 0) ? (total_lots / (double)n) : 0.0;
   double avg_dur    = (n > 0) ? (dur_sum / (double)n) : 0.0;
   double long_wr    = (longs  > 0) ? (100.0 * (double)lwins / (double)longs)  : 0.0;
   double short_wr   = (shorts > 0) ? (100.0 * (double)swins / (double)shorts) : 0.0;

   datetime t_from = ct[order[0]];
   datetime t_to   = ct[order[n - 1]];

   //--- 8) Build the HTML ------------------------------------------------
   string H = "";
   H += "<!DOCTYPE html><html lang='en'><head><meta charset='utf-8'>";
   H += "<meta name='viewport' content='width=device-width,initial-scale=1'>";
   H += "<title>Gold X9 - Backtest Report " + Symbol() + "</title>";
   H += "<style>";
   H += "body{margin:0;background:radial-gradient(1200px 600px at 20% -10%,#101a2c 0%,#0a0e17 55%,#080b12 100%);color:#e8f0fc;font-family:'Segoe UI',Arial,sans-serif}";
   H += ".wrap{max-width:1220px;margin:0 auto;padding:26px 20px 40px}";
   H += "h1{margin:0;font-size:23px;letter-spacing:2.4px;font-weight:700}";
   H += "h1 span{color:#00e5ff}";
   H += ".sub{color:#8fa0bb;font-size:12px;margin-top:6px}";
   H += ".badges{margin-top:12px;display:flex;flex-wrap:wrap;gap:8px}";
   H += ".badge{padding:3px 10px;border-radius:999px;font-size:11px;background:#101a2b;color:#38bdf8;border:1px solid #1c3f5c}";
   H += ".grid{display:grid;gap:14px;margin-top:14px}";
   H += ".g6{grid-template-columns:repeat(6,minmax(0,1fr))}";
   H += ".g3{grid-template-columns:repeat(3,minmax(0,1fr))}";
   H += ".g2{grid-template-columns:2fr 1fr}";
   H += ".g2b{grid-template-columns:1fr 1fr}";
   H += "@media(max-width:1000px){.g6{grid-template-columns:repeat(2,1fr)}.g3{grid-template-columns:1fr}.g2,.g2b{grid-template-columns:1fr}}";
   H += ".card{background:linear-gradient(180deg,#1a2232 0%,#131a27 100%);border:1px solid #2b3852;border-radius:14px;padding:15px 16px;box-shadow:0 0 0 1px rgba(0,229,255,.05),0 10px 26px rgba(0,0,0,.45)}";
   H += ".card h3{margin:0 0 12px;font-size:11px;letter-spacing:1.5px;color:#7fb2ff;text-transform:uppercase;font-weight:700}";
   H += ".kpi .lbl{font-size:10px;letter-spacing:1.2px;color:#8fa0bb;text-transform:uppercase}";
   H += ".kpi .v{font-size:20px;font-weight:700;margin-top:5px;font-family:Consolas,monospace}";
   H += ".kpi .s{font-size:10px;color:#6f7f99;margin-top:3px}";
   H += ".pos{color:#00eba0}.neg{color:#ff2e5b}.mut{color:#8fa0bb}";
   H += "table{width:100%;border-collapse:collapse;font-size:12px}";
   H += "th{color:#7fb2ff;text-align:left;font-weight:600;border-bottom:1px solid #2b3852;padding:7px 6px;font-size:10px;letter-spacing:1px;text-transform:uppercase}";
   H += "td{padding:6px;border-bottom:1px solid #1c2433;font-family:Consolas,monospace;font-size:11.5px}";
   H += "tbody tr:nth-child(even) td{background:#151c29}";
   H += ".r{text-align:right}.c{text-align:center}";
   H += ".track{background:#101623;border-radius:4px;height:8px;width:100%;overflow:hidden}";
   H += ".fill{height:100%;border-radius:4px}";
   H += ".mono{font-family:Consolas,monospace}";
   H += ".foot{color:#5b6880;font-size:11px;margin-top:22px;line-height:1.7}";
   H += ".split{display:flex;gap:16px;align-items:center;flex-wrap:wrap}";
   H += ".legend{font-size:12px;line-height:1.9}";
   H += ".dot{display:inline-block;width:9px;height:9px;border-radius:50%;margin-right:7px}";
   H += "</style></head><body><div class='wrap'>";

   //--- Header
   H += "<h1>GOLD X9 <span>BACKTEST REPORT</span></h1>";
   H += "<div class='sub'>" + (IsTesting() ? "Native MetaTrader 4 Strategy Tester analysis" : "Live / demo account analysis") + " - closed EA trades only</div>";
   H += "<div class='badges'>";
   H += "<span class='badge'>" + Symbol() + "</span>";
   H += "<span class='badge'>TF " + TFToString((ENUM_TIMEFRAMES)Period()) + "</span>";
   H += "<span class='badge'>" + TimeToString(t_from, TIME_DATE|TIME_MINUTES) + "  to  " + TimeToString(t_to, TIME_DATE|TIME_MINUTES) + "</span>";
   H += "<span class='badge' style='background:#0d2a1f;color:#00eba0;border-color:#166b4f'>GENERATED " + TimeToString(TimeLocal(), TIME_DATE|TIME_MINUTES) + "</span>";
   if(!final_report)
      H += "<span class='badge' style='background:#3a2a0a;color:#ffb800;border-color:#7a5a10'>SNAPSHOT - TEST STILL RUNNING</span>";
   else if(IsTesting())
      H += "<span class='badge' style='background:#0d2a1f;color:#00eba0;border-color:#166b4f'>FINAL</span>";
   else
      H += "<span class='badge' style='background:#101a2b;color:#38bdf8;border-color:#1c3f5c'>LIVE ACCOUNT REPORT</span>";
   H += "<span class='badge'>" + IntegerToString(n) + " closed trades</span>";
   H += "<span class='badge'>MAGIC " + IntegerToString(InpMagicNumber) + "+1..9</span>";
   if(InpLotSizingMethod == LOT_COMPOUND)
      H += "<span class='badge'>LOT COMPOUND " + DoubleToString(InpCompoundBaseLot, 2) + " +" +
           DoubleToString(InpCompoundStepLot, 2) + "/level</span>";
   else
      H += "<span class='badge'>LOT " + DoubleToString(InpFixedLotSize, 2) + " FIXED</span>";
   H += "<span class='badge'>" + AccountCurrency() + " - " + AccountCompany() + "</span>";
   H += "</div>";
   H += "<div class='card' style='margin-top:12px;padding:11px 14px'><span class='mut' style='font-size:11px;letter-spacing:1.2px'>DATA SOURCE&nbsp;&nbsp;</span>";
   H += "<span class='mono' style='font-size:11px'>history orders <b>" + IntegerToString(m_rep_hist_total) + "</b> &nbsp;|&nbsp; EA closed trades used <b class='pos'>" + IntegerToString(n) + "</b> &nbsp;|&nbsp; excluded: other symbol <b>" + IntegerToString(m_rep_other_sym) + "</b>, other magic <b>" + IntegerToString(m_rep_bad_magic) + "</b>, cancelled pendings <b>" + IntegerToString(m_rep_pending) + "</b></span>";
   H += "<div style='margin-top:6px'><span class='mut' style='font-size:11px;letter-spacing:1.2px'>MAGICS&nbsp;&nbsp;</span>" + BuildMagicDiagnostics() + "</div></div>";

   //--- Filters actually applied to this run
   string f_dis = "", f_hrs = "none", f_stop = "OFF";
   for(int i = 1; i <= 9; i++)
      if(CsvHasInt(InpDisableStrategies, i))
         f_dis = f_dis + ((StringLen(f_dis) > 0) ? "," : "") + "S" + IntegerToString(i);
   if(StringLen(f_dis) == 0) f_dis = "none";
   if(StringLen(InpBlockHours) > 0 && m_blocked_count > 0) f_hrs = InpBlockHours;
   if(InpMaxLossPerTradeUSD > 0.0) f_stop = "$" + DoubleToString(InpMaxLossPerTradeUSD, 2);
   H += "<div class='card' style='margin-top:12px;padding:11px 14px'><span class='mut' style='font-size:11px;letter-spacing:1.2px'>ACTIVE FILTERS&nbsp;&nbsp;</span>";
   H += "<span style='font-size:11.5px;font-family:Consolas,monospace'>disabled=" + f_dis +
        "  |  blocked hours=" + f_hrs +
        "  |  money stop=" + f_stop +
        "  |  pending expiry=" + DoubleToString(InpPendingExpiryHours, 1) + "h" +
        "  |  slippage=" + IntegerToString(InpSlippagePoints) + "pts";
   H += "  |  " + FreqToString(InpTradeFrequency) + " profile";
   if(InpLotSizingMethod == LOT_COMPOUND)
      H += "  |  lot=COMPOUND LADDER base " + DoubleToString(InpCompoundBaseLot, 2) +
           " (+" + DoubleToString(InpCompoundStepLot, 2) + "/level)</span>";
   else
      H += "  |  lot=" + DoubleToString(InpFixedLotSize, 2) + " fixed</span>";
   if(InpLotSizingMethod == LOT_COMPOUND)
      H += "<div class='sub' style='margin-top:4px'>Ladder: " + CompoundLadderText() +
           "   (current level L" + IntegerToString(m_comp_level) + ")</div>";
   H += "</div>";

   //--- KPI cards
   H += "<div class='grid g6'>";
   H += "<div class='card kpi'><div class='lbl'>Net Profit</div><div class='v " + RepCls(total_net) + "'>" + RepSignedMoney(total_net) + "</div><div class='s'>" + DoubleToString(net_pct, 2) + "% of start balance</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Profit Factor</div><div class='v " + ((pf >= 1.0) ? "pos" : "neg") + "'>" + DoubleToString(pf, 2) + "</div><div class='s'>GP " + RepMoney(gp) + " / GL " + RepMoney(gl) + "</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Win Rate</div><div class='v " + ((win_rate >= 50.0) ? "pos" : "mut") + "'>" + DoubleToString(win_rate, 1) + "%</div><div class='s'>" + IntegerToString(wins) + "W / " + IntegerToString(losses) + "L / " + IntegerToString(be) + "BE</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Max Drawdown</div><div class='v neg'>" + RepMoney(max_dd) + "</div><div class='s'>" + DoubleToString(max_dd_pct, 2) + "% peak-to-trough</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Expectancy</div><div class='v " + RepCls(expectancy) + "'>" + RepSignedMoney(expectancy) + "</div><div class='s'>per closed trade</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Recovery Factor</div><div class='v " + ((recovery >= 1.0) ? "pos" : "mut") + "'>" + DoubleToString(recovery, 2) + "</div><div class='s'>net / max drawdown</div></div>";
   H += "</div>";

   //--- Equity + drawdown graphs
   H += "<div class='grid g2'>";
   H += "<div class='card'><h3>Equity Curve - cumulative closed-trade P/L</h3>" + RepSvgCurve(eqs, 760, 240, "#00e5ff", true) + "</div>";
   H += "<div class='card'><h3>Drawdown (underwater, %)</h3>" + RepSvgCurve(dd_series, 460, 240, "#ff2e5b", true) + "</div>";
   H += "</div>";

   //--- Donut + monthly
   H += "<div class='grid g3'>";
   H += "<div class='card'><h3>Win Rate Circle</h3><div class='split'>" + RepSvgDonut(win_rate, DoubleToString(win_rate, 1) + "%");
   H += "<div class='legend'>";
   H += "<div><span class='dot' style='background:#00eba0'></span>Wins: <b class='pos'>" + IntegerToString(wins) + "</b></div>";
   H += "<div><span class='dot' style='background:#ff2e5b'></span>Losses: <b class='neg'>" + IntegerToString(losses) + "</b></div>";
   H += "<div><span class='dot' style='background:#38bdf8'></span>Long WR: <b>" + DoubleToString(long_wr, 1) + "%</b> (" + IntegerToString(longs) + ")</div>";
   H += "<div><span class='dot' style='background:#a855f7'></span>Short WR: <b>" + DoubleToString(short_wr, 1) + "%</b> (" + IntegerToString(shorts) + ")</div>";
   H += "</div></div></div>";
   H += "<div class='card'><h3>Strategy Contribution (S1-S9)</h3>";
   string lab_s[]; double val_s[];
   int sc = 0;
      for(int i = 0; i < 9; i++)
        {
         if(cnt_by_strat[i] <= 0) continue;
         ArrayResize(lab_s, sc + 1); ArrayResize(val_s, sc + 1);
         double swr = (cnt_by_strat[i] > 0) ? (100.0 * (double)win_by_strat[i] / (double)cnt_by_strat[i]) : 0.0;
         lab_s[sc] = "S" + IntegerToString(i + 1) + " " + IntegerToString(cnt_by_strat[i]) + "t " + DoubleToString(swr, 0) + "%";
         val_s[sc] = net_by_strat[i];
         sc++;
        }
   H += RepSvgBars(lab_s, val_s, 380, 26);
   H += "</div>";
   H += "<div class='card'><h3>Weekday P/L</h3>";
   string lab_w[]; double val_w[];
   int wc = 0;
      for(int i = 0; i < 7; i++)
        {
         if(cnt_by_dow[i] <= 0) continue;
         ArrayResize(lab_w, wc + 1); ArrayResize(val_w, wc + 1);
         lab_w[wc] = RepDowName(i) + " (" + IntegerToString(cnt_by_dow[i]) + ")";
         val_w[wc] = net_by_dow[i];
         wc++;
        }
   H += RepSvgBars(lab_w, val_w, 380, 26);
   H += "</div></div>";

   //--- Hour bars
   H += "<div class='card' style='margin-top:14px'><h3>Hour of Day P/L (server time)</h3>";
   string lab_h[]; double val_h[];
   int hc = 0;
      for(int i = 0; i < 24; i++)
        {
         if(cnt_by_hour[i] <= 0) continue;
         ArrayResize(lab_h, hc + 1); ArrayResize(val_h, hc + 1);
         lab_h[hc] = StringFormat("%02d:00", i);
         val_h[hc] = net_by_hour[i];
         hc++;
        }
   H += RepSvgBars(lab_h, val_h, 1140, 22);
   H += "</div>";

   //--- Per-strategy detail: PF, drawdown, worst trade
   double s_net[], s_gp[], s_gl[], s_worst[], s_run[], s_peak[], s_dd[];
   int    s_cnt[], s_win[];
   ArrayResize(s_net, 9);   ArrayResize(s_gp, 9);    ArrayResize(s_gl, 9);
   ArrayResize(s_worst, 9); ArrayResize(s_run, 9);   ArrayResize(s_peak, 9);
   ArrayResize(s_dd, 9);    ArrayResize(s_cnt, 9);   ArrayResize(s_win, 9);
   ArrayInitialize(s_net, 0.0);   ArrayInitialize(s_gp, 0.0);    ArrayInitialize(s_gl, 0.0);
   ArrayInitialize(s_worst, 0.0); ArrayInitialize(s_run, 0.0);   ArrayInitialize(s_peak, 0.0);
   ArrayInitialize(s_dd, 0.0);    ArrayInitialize(s_cnt, 0);     ArrayInitialize(s_win, 0);
   for(int i = 0; i < 9; i++)
     {
      s_net[i] = 0.0; s_gp[i] = 0.0; s_gl[i] = 0.0; s_worst[i] = 0.0;
      s_run[i] = 0.0; s_peak[i] = 0.0; s_dd[i] = 0.0; s_cnt[i] = 0; s_win[i] = 0;
     }
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      int si = magic[id] - InpMagicNumber - 1;
      if(si < 0 || si > 8) continue;
      double pv = net[id];
      s_cnt[si]++;
      s_net[si] += pv;
      if(pv > 0.0)      { s_win[si]++; s_gp[si] += pv; }
      else if(pv < 0.0) { s_gl[si] += MathAbs(pv); if(pv < s_worst[si]) s_worst[si] = pv; }
      s_run[si] += pv;
      if(s_run[si] > s_peak[si]) s_peak[si] = s_run[si];
      double sdrop = s_peak[si] - s_run[si];
      if(sdrop > s_dd[si]) s_dd[si] = sdrop;
     }

   double s_abs_max = 0.0;
   for(int i = 0; i < 9; i++)
      if(s_cnt[i] > 0 && MathAbs(s_net[i]) > s_abs_max) s_abs_max = MathAbs(s_net[i]);

   H += "<div class='card' style='margin-top:14px'><h3>Per-Strategy Detail - PF, Drawdown, Worst Trade</h3>";
   H += "<table><thead><tr><th>Strategy</th><th class='r'>Trades</th><th class='r'>Net</th><th class='r'>Win %</th><th class='r'>PF</th><th class='r'>Max DD</th><th class='r'>Worst trade</th><th style='width:20%'>Share of net</th></tr></thead><tbody>";
   for(int pass = 0; pass < 9; pass++)
     {
      int bi = -1;
      double bv = 0.0;
      for(int i = 0; i < 9; i++)
        {
         if(s_cnt[i] <= 0) continue;
         if(bi < 0 || s_net[i] > bv) { bi = i; bv = s_net[i]; }
        }
      if(bi < 0) break;
      double swr2  = (s_cnt[bi] > 0) ? (100.0 * (double)s_win[bi] / (double)s_cnt[bi]) : 0.0;
      double spf  = (s_gl[bi] > 0.0) ? (s_gp[bi] / s_gl[bi]) : 0.0;
      int    sbw  = (s_abs_max > 0.0) ? (int)MathRound((MathAbs(s_net[bi]) / s_abs_max) * 100.0) : 2;
      if(sbw < 2) sbw = 2;
      string sbc  = (s_net[bi] >= 0.0) ? "#00eba0" : "#ff2e5b";
      H += "<tr><td><b>S" + IntegerToString(bi + 1) + "</b></td>";
      H += "<td class='r'>" + IntegerToString(s_cnt[bi]) + "</td>";
      H += "<td class='r " + RepCls(s_net[bi]) + "'>" + RepSignedMoney(s_net[bi]) + "</td>";
      H += "<td class='r'>" + DoubleToString(swr2, 1) + "%</td>";
      H += "<td class='r'>" + ((s_gl[bi] > 0.0) ? DoubleToString(spf, 2) : "inf") + "</td>";
      H += "<td class='r'>" + RepMoney(s_dd[bi]) + "</td>";
      H += "<td class='r " + RepCls(s_worst[bi]) + "'>" + RepSignedMoney(s_worst[bi]) + "</td>";
      H += "<td><div class='track'><div class='fill' style='width:" + IntegerToString(sbw) + "%;background:" + sbc + "'></div></div></td></tr>";
      s_cnt[bi] = -1;
     }
   H += "</tbody></table>";
   H += "<div class='sub' style='margin-top:8px'>Max DD is the largest peak-to-trough swing of that strategy's own cumulative P/L (closed trades only).</div>";
   H += "</div>";

   //--- Loss distribution
   int    lb_cnt[]; double lb_sum[]; string lb_lab[];
   ArrayResize(lb_cnt, 6); ArrayResize(lb_sum, 6); ArrayResize(lb_lab, 6);
   ArrayInitialize(lb_cnt, 0);   ArrayInitialize(lb_sum, 0.0);
   for(int i = 0; i < 6; i++) { lb_cnt[i] = 0; lb_sum[i] = 0.0; lb_lab[i] = ""; }
   lb_lab[0] = "up to $5";
   lb_lab[1] = "$5 - $10";
   lb_lab[2] = "$10 - $25";
   lb_lab[3] = "$25 - $50";
   lb_lab[4] = "$50 - $100";
   lb_lab[5] = "> $100";
   int loss_total_n = 0;
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      if(net[id] >= 0.0) continue;
      loss_total_n++;
      double a = MathAbs(net[id]);
      int b = 5;
      if(a <= 5.0) b = 0;
      else if(a <= 10.0) b = 1;
      else if(a <= 25.0) b = 2;
      else if(a <= 50.0) b = 3;
      else if(a <= 100.0) b = 4;
      lb_cnt[b]++; lb_sum[b] += net[id];
     }

   H += "<div class='grid g2b'>";
   H += "<div class='card'><h3>Loss Distribution (bucket / count / total)</h3>";
   string lab_lb[]; double val_lb[];
   int lbc = 0;
   for(int i = 0; i < 6; i++)
     {
      if(lb_cnt[i] <= 0) continue;
      ArrayResize(lab_lb, lbc + 1); ArrayResize(val_lb, lbc + 1);
      lab_lb[lbc] = lb_lab[i] + " x" + IntegerToString(lb_cnt[i]);
      val_lb[lbc] = lb_sum[i];
      lbc++;
     }
   if(lbc > 0)
      H += RepSvgBars(lab_lb, val_lb, 520, 24);
   else
      H += "<div class='sub'>No losing trades.</div>";
   H += "<table style='margin-top:10px'><thead><tr><th>Bucket</th><th class='r'>Trades</th><th class='r'>Total</th><th class='r'>Avg</th></tr></thead><tbody>";
   for(int i = 0; i < 6; i++)
     {
      if(lb_cnt[i] <= 0) continue;
      H += "<tr><td>" + lb_lab[i] + "</td><td class='r'>" + IntegerToString(lb_cnt[i]) + "</td>";
      H += "<td class='r neg'>" + RepSignedMoney(lb_sum[i]) + "</td>";
      H += "<td class='r neg'>" + RepSignedMoney(lb_sum[i] / (double)lb_cnt[i]) + "</td></tr>";
     }
   H += "</tbody></table></div>";

   //--- Exposure / concurrency
   int      max_conc = 0; datetime max_conc_t = 0;
   double   conc_sum = 0.0;
   if(n <= 4000)
     {
      for(int a = 0; a < n; a++)
        {
         int ia = order[a];
         if(ot[ia] <= 0 || ct[ia] <= 0) continue;
         int ccount = 0;
         for(int b2 = 0; b2 < n; b2++)
           {
            int ib = order[b2];
            if(ot[ib] <= 0 || ct[ib] <= 0) continue;
            if(ot[ib] < ct[ia] && ct[ib] > ot[ia]) ccount++;
           }
         if(ccount > max_conc) { max_conc = ccount; max_conc_t = ct[ia]; }
        }
     }
   datetime first_open = 0, last_close = 0;
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      if(ot[id] > 0 && (first_open == 0 || ot[id] < first_open)) first_open = ot[id];
      if(ct[id] > last_close) last_close = ct[id];
      conc_sum += dur[id];
     }
   double span_min = (first_open > 0 && last_close > first_open) ? (double)(last_close - first_open) / 60.0 : 0.0;
   double avg_conc = (span_min > 0.0) ? conc_sum / span_min : 0.0;

   int day_keys[]; int day_cnt[]; int dcount = 0;
   for(int k = 0; k < n; k++)
     {
      int id  = order[k];
      int dk  = (int)(ct[id] / 86400);
      int fnd = -1;
      for(int d = 0; d < dcount; d++) { if(day_keys[d] == dk) { fnd = d; break; } }
      if(fnd < 0)
        {
         ArrayResize(day_keys, dcount + 1); ArrayResize(day_cnt, dcount + 1);
         day_keys[dcount] = dk; day_cnt[dcount] = 0; fnd = dcount; dcount++;
        }
      day_cnt[fnd]++;
     }
   int max_day_trades = 0;
   for(int d = 0; d < dcount; d++) if(day_cnt[d] > max_day_trades) max_day_trades = day_cnt[d];

   H += "<div class='card'><h3>Exposure &amp; Concentration</h3>";
   H += "<table><tbody>";
   H += "<tr><td class='mut'>Max simultaneous positions</td><td class='r'><b>" + IntegerToString(max_conc) + "</b>" + ((max_conc_t > 0) ? "  <span class='mut'>at " + TimeToString(max_conc_t, TIME_DATE|TIME_MINUTES) + "</span>" : "") + "</td></tr>";
   H += "<tr><td class='mut'>Average simultaneous positions</td><td class='r'>" + DoubleToString(avg_conc, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Trades per calendar day (avg)</td><td class='r'>" + DoubleToString((dcount > 0) ? (double)n / (double)dcount : 0.0, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Max trades closed in one day</td><td class='r'>" + IntegerToString(max_day_trades) + "</td></tr>";
   H += "<tr><td class='mut'>Losing trades</td><td class='r'>" + IntegerToString(loss_total_n) + "</td></tr>";
   H += "<tr><td class='mut'>Worst single trade</td><td class='r neg'>" + RepSignedMoney(worst_trade) + "</td></tr>";
   H += "<tr><td class='mut'>Worst trade as % of start balance</td><td class='r neg'>" + DoubleToString((start_bal > 0.0) ? MathAbs(worst_trade) / start_bal * 100.0 : 0.0, 1) + "%</td></tr>";
   H += "</tbody></table></div></div>";

   //--- Top 10 worst trades
   H += "<div class='card' style='margin-top:14px'><h3>Top 10 Worst Trades</h3>";
   H += "<table><thead><tr><th>#</th><th>Close time</th><th>Dir</th><th class='r'>Lots</th><th class='r'>Net</th><th class='r'>Held</th><th class='r'>Strategy</th></tr></thead><tbody>";
   bool pick_used[]; ArrayResize(pick_used, n);
   for(int i = 0; i < n; i++) pick_used[i] = false;
   for(int wsel = 0; wsel < 10 && wsel < n; wsel++)
     {
      int    bpos = -1;
      double bval = 0.0;
      for(int k = 0; k < n; k++)
        {
         if(pick_used[k]) continue;
         if(net[order[k]] > 0.0) continue;
         if(bpos < 0 || net[order[k]] < bval) { bpos = k; bval = net[order[k]]; }
        }
      if(bpos < 0) break;
      pick_used[bpos] = true;
      int id = order[bpos];
      string dir = (typ[id] == OP_BUY) ? "BUY" : "SELL";
      string dc  = (typ[id] == OP_BUY) ? "#38bdf8" : "#ff5f82";
      H += "<tr><td class='mut'>" + IntegerToString(bpos + 1) + "</td>";
      H += "<td>" + TimeToString(ct[id], TIME_DATE|TIME_MINUTES) + "</td>";
      H += "<td style='color:" + dc + ";font-weight:700'>" + dir + "</td>";
      H += "<td class='r'>" + DoubleToString(lots[id], 2) + "</td>";
      H += "<td class='r neg'>" + RepSignedMoney(net[id]) + "</td>";
      H += "<td class='r mut'>" + RepDur(dur[id]) + "</td>";
      H += "<td class='r mut'>S" + IntegerToString(magic[id] - InpMagicNumber) + "</td></tr>";
     }
   H += "</tbody></table></div>";

   //--- Monthly heat table + 5-day table
   H += "<div class='grid g2b'>";
   H += "<div class='card'><h3>Monthly Performance</h3>";
   H += "<table><thead><tr><th>Month</th><th class='r'>Net</th><th class='r'>Trades</th><th class='r'>Win %</th><th style='width:34%'>Share</th></tr></thead><tbody>";
   int m_rows = 0;
   for(int m = mcount - 1; m >= 0 && m_rows < 24; m--)
     {
      int yyyy = mkey[m] / 100;
      int mm   = mkey[m] - yyyy * 100;
      int bw   = (month_max > 0.0) ? (int)MathRound((MathAbs(mnet[m]) / month_max) * 100.0) : 0;
      if(bw < 2) bw = 2;
      string barcol = (mnet[m] >= 0.0) ? "#00eba0" : "#ff2e5b";
      double mwr = (mcnt[m] > 0) ? (100.0 * (double)mwin[m] / (double)mcnt[m]) : 0.0;
      H += "<tr><td>" + StringFormat("%04d.%02d", yyyy, mm) + "</td>";
      H += "<td class='r " + RepCls(mnet[m]) + "'>" + RepSignedMoney(mnet[m]) + "</td>";
      H += "<td class='r'>" + IntegerToString(mcnt[m]) + "</td>";
      H += "<td class='r'>" + DoubleToString(mwr, 0) + "%</td>";
      H += "<td><div class='track'><div class='fill' style='width:" + IntegerToString(bw) + "%;background:" + barcol + "'></div></div></td></tr>";
      m_rows++;
     }
   H += "</tbody></table></div>";

   H += "<div class='card'><h3>Last 5 Trading Days</h3>";
   H += "<table><thead><tr><th>Date</th><th class='r'>Lots</th><th class='r'>Trades</th><th class='r'>Profit</th><th class='r'>Gain</th><th class='r'>W/R</th></tr></thead><tbody>";
   int shown5 = (m_pa_day_count < 5) ? m_pa_day_count : 5;
   for(int d = 0; d < shown5; d++)
     {
      H += "<tr><td style='background:" + RepHeat(m_pa_days[d].profit, (MathAbs(day_best) > MathAbs(day_worst) ? MathAbs(day_best) : MathAbs(day_worst))) + "'>" + PaDateString(m_pa_days[d].day_id) + "</td>";
      H += "<td class='r'>" + DoubleToString(m_pa_days[d].lots, 2) + "</td>";
      H += "<td class='r'>" + IntegerToString(m_pa_days[d].wins + m_pa_days[d].losses) + "</td>";
      H += "<td class='r " + RepCls(m_pa_days[d].profit) + "'>" + RepSignedMoney(m_pa_days[d].profit) + "</td>";
      H += "<td class='r " + RepCls(m_pa_days[d].gain_pct) + "'>" + StringFormat("%+.2f%%", m_pa_days[d].gain_pct) + "</td>";
      H += "<td class='r'>" + DoubleToString(m_pa_days[d].win_rate, 0) + "%</td></tr>";
     }
   if(shown5 == 0)
      H += "<tr><td colspan='6' class='mut c'>no closed trades yet</td></tr>";
   H += "</tbody></table>";
   H += "<div class='sub' style='margin-top:10px'>Best day " + RepSignedMoney(day_best) + "  |  Worst day " + RepSignedMoney(day_worst) + "</div>";
   H += "</div></div>";

   //--- Detailed stats
   H += "<div class='card' style='margin-top:14px'><h3>Detailed Statistics</h3>";
   H += "<div class='grid g3' style='margin-top:0;gap:10px'>";
   H += "<table><tbody>";
   H += "<tr><td class='mut'>Start balance (est.)</td><td class='r'>" + RepMoney(start_bal) + "</td></tr>";
   H += "<tr><td class='mut'>Final balance</td><td class='r'>" + RepMoney(final_bal) + "</td></tr>";
   H += "<tr><td class='mut'>Total net profit</td><td class='r " + RepCls(total_net) + "'>" + RepSignedMoney(total_net) + "</td></tr>";
   H += "<tr><td class='mut'>Return on start balance</td><td class='r " + RepCls(net_pct) + "'>" + StringFormat("%+.2f%%", net_pct) + "</td></tr>";
   H += "<tr><td class='mut'>Gross profit</td><td class='r pos'>" + RepMoney(gp) + "</td></tr>";
   H += "<tr><td class='mut'>Gross loss</td><td class='r neg'>" + RepMoney(gl) + "</td></tr>";
   H += "<tr><td class='mut'>Profit factor</td><td class='r'>" + DoubleToString(pf, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Expected payoff</td><td class='r " + RepCls(expectancy) + "'>" + RepSignedMoney(expectancy) + "</td></tr>";
   H += "<tr><td class='mut'>Recovery factor</td><td class='r'>" + DoubleToString(recovery, 2) + "</td></tr>";
   H += "</tbody></table>";
   H += "<table><tbody>";
   H += "<tr><td class='mut'>Total trades</td><td class='r'>" + IntegerToString(n) + "</td></tr>";
   H += "<tr><td class='mut'>Winning / losing / BE</td><td class='r'>" + IntegerToString(wins) + " / " + IntegerToString(losses) + " / " + IntegerToString(be) + "</td></tr>";
   H += "<tr><td class='mut'>Win rate</td><td class='r'>" + DoubleToString(win_rate, 1) + "%</td></tr>";
   H += "<tr><td class='mut'>Average win</td><td class='r pos'>" + RepMoney(avg_win) + "</td></tr>";
   H += "<tr><td class='mut'>Average loss</td><td class='r neg'>" + RepMoney(avg_loss) + "</td></tr>";
   H += "<tr><td class='mut'>Payoff ratio</td><td class='r'>" + DoubleToString(payoff, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Largest win</td><td class='r pos'>" + RepMoney(best_trade) + "</td></tr>";
   H += "<tr><td class='mut'>Largest loss</td><td class='r neg'>" + RepMoney(worst_trade) + "</td></tr>";
   H += "<tr><td class='mut'>Max consecutive wins / losses</td><td class='r'>" + IntegerToString(max_w) + " / " + IntegerToString(max_l) + "</td></tr>";
   H += "</tbody></table>";
   H += "<table><tbody>";
   H += "<tr><td class='mut'>Max drawdown</td><td class='r neg'>" + RepMoney(max_dd) + " (" + DoubleToString(max_dd_pct, 2) + "%)</td></tr>";
   H += "<tr><td class='mut'>Total volume</td><td class='r'>" + DoubleToString(total_lots, 2) + " lots</td></tr>";
   H += "<tr><td class='mut'>Average lot per trade</td><td class='r'>" + DoubleToString(avg_lots, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Long trades / win %</td><td class='r'>" + IntegerToString(longs) + " / " + DoubleToString(long_wr, 1) + "%</td></tr>";
   H += "<tr><td class='mut'>Short trades / win %</td><td class='r'>" + IntegerToString(shorts) + " / " + DoubleToString(short_wr, 1) + "%</td></tr>";
   H += "<tr><td class='mut'>Average holding time</td><td class='r'>" + RepDur(avg_dur) + "</td></tr>";
   H += "<tr><td class='mut'>Longest holding time</td><td class='r'>" + RepDur(dur_max) + "</td></tr>";
   H += "<tr><td class='mut'>Trading days</td><td class='r'>" + IntegerToString(m_pa_day_count) + "</td></tr>";
   H += "<tr><td class='mut'>Avg profit per trading day</td><td class='r " + RepCls((m_pa_day_count > 0) ? total_net / (double)m_pa_day_count : 0.0) + "'>" + RepSignedMoney((m_pa_day_count > 0) ? total_net / (double)m_pa_day_count : 0.0) + "</td></tr>";
   H += "</tbody></table>";
   H += "</div></div>";

   //--- What-if scenarios
   double wi_base = 0.0, wi_strat = 0.0, wi_hour = 0.0, wi_both = 0.0;
   int    wi_c_base = 0, wi_c_strat = 0, wi_c_hour = 0, wi_c_both = 0;
   double top_w[];
   ArrayResize(top_w, 5);
   ArrayInitialize(top_w, 0.0);
   for(int i = 0; i < 5; i++) top_w[i] = 0.0;
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      double pv = net[id];
      int si = magic[id] - InpMagicNumber - 1;
      int hr = TimeHour(ct[id]);
      bool drop_s = (si == 1 || si == 2 || si == 8);
      bool drop_h = CsvHasInt(InpBlockHours, hr);
      wi_base += pv;  wi_c_base++;
      if(!drop_s) { wi_strat += pv; wi_c_strat++; }
      if(!drop_h) { wi_hour  += pv; wi_c_hour++; }
      if(!drop_s && !drop_h) { wi_both += pv; wi_c_both++; }
      if(pv > top_w[4])
        {
         top_w[4] = pv;
         for(int q = 4; q > 0; q--)
           {
            if(top_w[q] > top_w[q - 1])
              {
               double tmp = top_w[q]; top_w[q] = top_w[q - 1]; top_w[q - 1] = tmp;
              }
           }
        }
     }
   double best1 = top_w[0];
   double best5 = top_w[0] + top_w[1] + top_w[2] + top_w[3] + top_w[4];

   H += "<div class='grid g2b'>";
   H += "<div class='card'><h3>What-If Scenarios (closed trades only)</h3>";
   H += "<table><thead><tr><th>Scenario</th><th class='r'>Trades</th><th class='r'>Net</th><th class='r'>vs base</th></tr></thead><tbody>";
   H += "<tr><td>Base run</td><td class='r'>" + IntegerToString(wi_c_base) + "</td><td class='r " + RepCls(wi_base) + "'>" + RepSignedMoney(wi_base) + "</td><td class='r mut'>-</td></tr>";
   H += "<tr><td>Without S2 + S3 + S9</td><td class='r'>" + IntegerToString(wi_c_strat) + "</td><td class='r " + RepCls(wi_strat) + "'>" + RepSignedMoney(wi_strat) + "</td><td class='r " + RepCls(wi_strat - wi_base) + "'>" + RepSignedMoney(wi_strat - wi_base) + "</td></tr>";
   H += "<tr><td>Without hours " + InpBlockHours + "</td><td class='r'>" + IntegerToString(wi_c_hour) + "</td><td class='r " + RepCls(wi_hour) + "'>" + RepSignedMoney(wi_hour) + "</td><td class='r " + RepCls(wi_hour - wi_base) + "'>" + RepSignedMoney(wi_hour - wi_base) + "</td></tr>";
   H += "<tr><td>Both filters</td><td class='r'>" + IntegerToString(wi_c_both) + "</td><td class='r " + RepCls(wi_both) + "'>" + RepSignedMoney(wi_both) + "</td><td class='r " + RepCls(wi_both - wi_base) + "'>" + RepSignedMoney(wi_both - wi_base) + "</td></tr>";
   H += "<tr><td>Without best trade</td><td class='r'>" + IntegerToString((wi_c_base > 1) ? wi_c_base - 1 : 0) + "</td><td class='r " + RepCls(wi_base - best1) + "'>" + RepSignedMoney(wi_base - best1) + "</td><td class='r " + RepCls(-best1) + "'>" + RepSignedMoney(-best1) + "</td></tr>";
   H += "<tr><td>Without best 5 trades</td><td class='r'>" + IntegerToString((wi_c_base > 5) ? wi_c_base - 5 : 0) + "</td><td class='r " + RepCls(wi_base - best5) + "'>" + RepSignedMoney(wi_base - best5) + "</td><td class='r " + RepCls(-best5) + "'>" + RepSignedMoney(-best5) + "</td></tr>";
   H += "</tbody></table>";
   H += "<div class='sub' style='margin-top:8px'>What-if applies the filter to the trades that already ran (no re-entry effects). Values come from input block 6.</div>";
   H += "</div>";

   //--- Slippage / spread stress
   double tv = MarketInfo(Symbol(), MODE_TICKVALUE);
   double ts = MarketInfo(Symbol(), MODE_TICKSIZE);
   double per_unit = (ts > 0.0) ? tv / ts : 0.0;
   H += "<div class='card'><h3>Slippage Stress Test</h3>";
   H += "<table><thead><tr><th>Extra slippage</th><th class='r'>Cost</th><th class='r'>Net after</th><th class='r'>% of net kept</th></tr></thead><tbody>";
   int lv[]; int lvn = ParseCsvInts(InpHtmlStressPoints, lv);
   for(int r2 = 0; r2 < lvn; r2++)
     {
      double scost = 0.0;
      for(int k = 0; k < n; k++)
         scost += lots[order[k]] * per_unit * (double)lv[r2] * Point;
      double safter = total_net - scost;
      double skept  = (MathAbs(total_net) > 0.0) ? (safter / total_net) * 100.0 : 0.0;
      H += "<tr><td>" + IntegerToString(lv[r2]) + " points / trade</td><td class='r neg'>-" + RepMoney(scost) + "</td>";
      H += "<td class='r " + RepCls(safter) + "'>" + RepSignedMoney(safter) + "</td>";
      H += "<td class='r'>" + DoubleToString(skept, 1) + "%</td></tr>";
     }
   H += "<tr><td>No extra slippage (as tested)</td><td class='r'>$0.00</td><td class='r " + RepCls(total_net) + "'>" + RepSignedMoney(total_net) + "</td><td class='r'>100.0%</td></tr>";
   H += "</tbody></table>";
   H += "<div class='sub' style='margin-top:8px'>Cost = lots x contract value x points on every closed trade. On XAUUSDr 0.01 lot, 25 points = $0.25 per trade.</div>";
   H += "</div></div>";

   //--- Trade list (newest first, capped)
   int cap = 300;
   int rows_shown = 0;
   H += "<div class='card' style='margin-top:14px'><h3>Closed Trades (newest first, max " + IntegerToString(cap) + ")</h3>";
   H += "<table><thead><tr><th>#</th><th>Close time</th><th>Dir</th><th class='r'>Lots</th><th class='r'>Net</th><th class='r'>Held</th><th class='r'>Strategy</th></tr></thead><tbody>";
   for(int k = n - 1; k >= 0 && rows_shown < cap; k--)
     {
      int id = order[k];
      string dir = (typ[id] == OP_BUY) ? "BUY" : "SELL";
      string dcol = (typ[id] == OP_BUY) ? "#38bdf8" : "#ff5f82";
      H += "<tr>";
      H += "<td class='mut'>" + IntegerToString(k + 1) + "</td>";
      H += "<td>" + TimeToString(ct[id], TIME_DATE|TIME_MINUTES) + "</td>";
      H += "<td style='color:" + dcol + ";font-weight:700'>" + dir + "</td>";
      H += "<td class='r'>" + DoubleToString(lots[id], 2) + "</td>";
      H += "<td class='r " + RepCls(net[id]) + "'>" + RepSignedMoney(net[id]) + "</td>";
      H += "<td class='r mut'>" + RepDur(dur[id]) + "</td>";
      H += "<td class='r mut'>S" + IntegerToString(magic[id] - InpMagicNumber) + "</td>";
      H += "</tr>";
      rows_shown++;
     }
   H += "</tbody></table>";
   if(n > cap)
      H += "<div class='sub' style='margin-top:8px'>Showing the most recent " + IntegerToString(cap) + " of " + IntegerToString(n) + " closed trades.</div>";
   H += "</div>";

   //--- Footer
   H += "<div class='foot'>Generated " + TimeToString(TimeLocal(), TIME_DATE|TIME_SECONDS) + " by Gold X9 EA build 5.44 ARCTIC (MQL4 native, offline report).<br>";
   H += "Start balance is an estimate (current balance minus total EA net profit) so deposits/withdrawals made during the run are not represented.<br>";
   H += "All figures are net of commission and swap, closed EA trades only (symbol " + Symbol() + ", magic " + IntegerToString(InpMagicNumber + 1) + ".." + IntegerToString(InpMagicNumber + 9) + ").</div>";
   H += "</div></body></html>";

   //--- 9) File name + write (MQL4\Files AND Common\Files)
   RepWriteFile(ReportBaseName(), H, final_report);

   //--- 9b) Full CSV export of every closed trade
   if(InpHtmlCsvExport && final_report)
     {
      string csv = "ticket;open_time;close_time;direction;lots;strategy;magic;duration_min;net\r\n";
      for(int k = 0; k < n; k++)
        {
         int id = order[k];
         csv = csv + IntegerToString(m_rep_tickets[id]) + ";" +
               TimeToString(ot[id], TIME_DATE|TIME_SECONDS) + ";" +
               TimeToString(ct[id], TIME_DATE|TIME_SECONDS) + ";" +
               ((typ[id] == OP_BUY) ? "BUY" : "SELL") + ";" +
               DoubleToString(lots[id], 2) + ";" +
               "S" + IntegerToString(magic[id] - InpMagicNumber) + ";" +
               IntegerToString(magic[id]) + ";" +
               IntegerToString((int)MathRound(dur[id])) + ";" +
               DoubleToString(net[id], 2) + "\r\n";
        }
      bool csv_local  = RepWriteTo(ReportBaseName() + "_trades.csv", csv, false);
      bool csv_common = RepWriteTo(ReportBaseName() + "_trades.csv", csv, true);
      if(!IsOptimization())
         Print("Gold X9 trade CSV: ", IntegerToString(n), " rows -> local=",
               (csv_local ? "OK" : "FAIL"), " common=", (csv_common ? "OK" : "FAIL"));
     }
   if(final_report)
      Print("Gold X9 report data: history=", m_rep_hist_total, " EA trades=", n,
            " other-symbol=", m_rep_other_sym, " other-magic=", m_rep_bad_magic,
            " pending=", m_rep_pending, " net=", DoubleToString(total_net, 2));
  }

//==================================================================
//  SELF-CONTAINED BUILD - the entire Premium UI is inlined below.
//  This file has NO #include, so a stale MQL4\Include copy can never be
//  compiled by mistake. One file, one hash, no ambiguity.
//==================================================================
// GOLD X9 PREMIUM UI - BUILD r12 (2026-12-10) - OBJ_BUTTON hotspots, non-selectable panels
// BUILD r4, you are compiling a stale copy. MD5 must be checked against dist/.
//+------------------------------------------------------------------+
//|                                        Gold_X9_UI_Premium.mqh    |
//|  GOLD X9 - PREMIUM BLACK & GOLD TERMINAL UI                       |
//|                                                                   |
//|  Asset-driven renderer: every panel skin, button, gauge, icon and |
//|  chart frame is rasterized at runtime into an OBJ_BITMAP_LABEL    |
//|  (via ResourceCreate) at its exact pixel size, so the terminal    |
//|  output matches the approved design 1:1 at any chart size.        |
//|                                                                   |
//|  Architecture                                                     |
//|    layer 0  native MT4 chart candles (real market data)           |
//|    layer 1  backdrop + panel skins      OBJ_BITMAP_LABEL (ARGB)   |
//|    layer 2  icons / gauges / bars       baked into the same skins |
//|    layer 3  all text                    OBJ_LABEL (crisp, cheap)  |
//|                                                                   |
//|  MT4 has no blur/glass compositing. Every "glow" here is an       |
//|  additive (screen) blend of pre-computed gradients rasterized     |
//|  into the bitmap - an approximation, not native blur.             |
//+------------------------------------------------------------------+

//==================================================================
// 1. DESIGN TOKENS
//==================================================================
#define PU_PFX      "GX9P_"
#define PU_RES      "::GX9P_R_"

//--- metallic gold ramp -------------------------------------------------
#define PU_GOLD_HI  C'255,238,170'
#define PU_GOLD_L   C'250,202,92'
#define PU_GOLD     C'222,164,46'
#define PU_GOLD_D   C'146,98,18'
#define PU_GOLD_DD  C'78,50,8'
//--- surfaces ----------------------------------------------------------
#define PU_BG_PAGE  C'10,11,13'
#define PU_PANEL_T  C'23,25,29'
#define PU_PANEL_B  C'13,14,17'
#define PU_PANEL_W  C'26,22,16'
#define PU_CARD_T   C'27,31,37'
#define PU_CARD_B   C'15,19,24'
#define PU_HDR_T    C'26,29,34'
#define PU_LINE     C'44,48,55'
#define PU_LINE_W   C'58,46,24'
#define PU_CHART    C'5,7,10'
//--- type --------------------------------------------------------------
#define PU_TXT_HI   C'240,244,250'
#define PU_TXT      C'214,221,231'
#define PU_TXT_MUT  C'138,148,163'
#define PU_TXT_DIM  C'92,101,114'
#define PU_GOLD_TXT C'255,199,84'
#define PU_GOLD_SH  C'92,54,8'
//--- state -------------------------------------------------------------
#define PU_GREEN    C'34,226,122'
#define PU_GREEN_D  C'12,96,52'
#define PU_RED      C'255,74,92'
#define PU_RED_D    C'104,20,28'
#define PU_AMBER    C'255,184,48'
#define PU_CYAN     C'46,196,232'
#define PU_BLUE     C'64,150,245'
#define PU_PURPLE   C'138,120,255'
//--- dock button bases (sampled from the approved design) --------------
#define PU_BTN_RED    C'58,12,16'
#define PU_BTN_GREEN  C'8,40,24'
#define PU_BTN_AMBER  C'44,26,8'
#define PU_BTN_BLUE   C'12,30,52'
#define PU_BTN_PURPLE C'32,18,56'
#define PU_BTN_TEAL   C'8,34,46'

#define PU_FONT      "Segoe UI"
#define PU_FONT_B    "Segoe UI Semibold"
#define PU_MONO      "Consolas"

//==================================================================
// 2. GLOBALS
//==================================================================
//--- UI-owned state (the visual system owns these); the trading core only
//--- reads g_trading_stopped, never writes it.
bool   g_trading_stopped = false;
bool   g_arctic_wiped    = false;
int    g_arctic_cell_h   = 56;

uint   g_pu_buf[];            // scratch raster buffer
int    g_pu_bw = 0;           // buffer width (for the current skin)
int    g_pu_bh = 0;
int    g_pu_lay_w = -1;       // size the current layout was built for
int    g_pu_lay_h = -1;
int    g_pu_lay_s = -1;       // price/date scale signature
bool   g_pu_built = false;
string g_pu_res_list[256];
int    g_pu_res_n = 0;
int    g_pu_dock_hover = -1;
int    g_pu_mx = -1, g_pu_my = -1;   // last known cursor, cached from MOUSE_MOVE
int    g_pu_cmdb_hover = -1;
string g_pu_last_action = "";
int    g_pu_dock_state  = -1;
string g_pu_risk_key    = "";
int    g_pu_axis_w      = 48;
int    g_pu_bg_w        = -1;
int    g_pu_bg_h        = -1;
int    g_pu_dock_press  = -1;
int    g_pu_press_idx   = -1;
uint   g_pu_click_ms    = 0;
bool   g_pu_show_grid   = false;
bool   g_pu_show_orders = true;

//--- layout (pixel rectangles) ----------------------------------------
int L_brand[4], L_account[4], L_risk[4], L_trades[4], L_strat[4];
int L_tele[4], L_chart[4], L_plot[4], L_cmd[4], L_dock[4];
int L_pahead[4], L_pakpi[4], L_paperf[4], L_paeq[4];
double g_pu_s = 1.0;

//--- nine command buttons ---------------------------------------------
#define PU_DOCK_N 9
string  PU_DOCK_KEY[PU_DOCK_N]  = {"closeall","closebuys","closesells",
                                   "delpend","breakeven","trailing",
                                   "pause","resume","resethalt"};
string  PU_DOCK_TXT[PU_DOCK_N]  = {"Close\nAll","Close\nBuys","Close\nSells",
                                   "Delete\nPending","Breakeven","Trailing\nH-Line",
                                   "Pause","Resume","Reset\nHalt"};
color   PU_DOCK_BASE[PU_DOCK_N] = {PU_BTN_RED,PU_BTN_GREEN,PU_BTN_RED,
                                   PU_BTN_AMBER,PU_BTN_BLUE,PU_BTN_PURPLE,
                                   PU_BTN_TEAL,C'8,40,24',PU_BTN_TEAL};
//--- glyph / frame accents, sampled from the approved render
#define PU_GLOW_X      C'255,84,96'
#define PU_GLOW_CART_B C'52,226,132'
#define PU_GLOW_CART_S C'255,94,108'
#define PU_GLOW_TRASH  C'255,168,48'
#define PU_GLOW_SCALE  C'56,196,246'
#define PU_GLOW_TRAIL  C'214,120,255'
#define PU_GLOW_PAUSE  C'78,214,232'
#define PU_GLOW_PLAY   C'48,226,124'
#define PU_GLOW_RESET  C'72,214,240'
color   PU_DOCK_GLOW[PU_DOCK_N] = {PU_GLOW_X,PU_GLOW_CART_B,PU_GLOW_CART_S,
                                   PU_GLOW_TRASH,PU_GLOW_SCALE,PU_GLOW_TRAIL,
                                   PU_GLOW_PAUSE,PU_GLOW_PLAY,PU_GLOW_RESET};
int     L_dock_btn[PU_DOCK_N][4];

//--- profit analyser period chips -------------------------------------
#define PU_PA_CHIPS 4
string  PU_PA_CHIP[PU_PA_CHIPS] = {"ALL","TODAY","W1","MN"};
int     L_pa_chip[PU_PA_CHIPS][4];
int     g_pu_pa_chip = 0;

//--- equity window buttons --------------------------------------------
#define PU_EQ_BTNS 3
string  PU_EQ_BTN[PU_EQ_BTNS] = {"ALL","TODAY","HWM"};
int     L_eq_btn[PU_EQ_BTNS][4];
int     g_pu_eq_btn = 0;
int     L_eq_expand[4];

//--- chart command bar -------------------------------------------------
#define PU_TF_N 7
string  PU_TF[PU_TF_N] = {"M1","M5","M15","M30","H1","H4","D1"};
int     PU_TF_PERIOD[PU_TF_N] = {PERIOD_M1,PERIOD_M5,PERIOD_M15,PERIOD_M30,
                                 PERIOD_H1,PERIOD_H4,PERIOD_D1};
int     L_tf_chip[PU_TF_N][4];
#define PU_TOOL_N 4
string  PU_TOOL[PU_TOOL_N] = {"grid","orders","swings","highlow"};
string  PU_TOOL_TXT[PU_TOOL_N] = {"Grid","Orders","Swings","High-Low"};
int     L_tool[PU_TOOL_N][4];
#define PU_NAV_N 3
int     L_nav[PU_NAV_N][4];
int     L_replay[4], L_zoom[4], L_expand[4], L_gear[4];

//--- close / minimise affordances -------------------------------------
int L_close_risk[4], L_close_trades[4];
int L_axis[4];              // in-bezel price ruler (native scale lives here)

//--- dynamic value cache (repaint only when it really changed) ---------
double d_balance=-1, d_equity=-1, d_free=-1, d_margin=-1, d_dailydd=-1, d_totaldd=-1;
double d_net=-1, d_winrate=-1, d_pf=-1, d_kpi_trades=-1;
string d_clock = "", d_cd = "", d_date = "";
string g_pu_cd_text = "00:00";
int    g_pu_eq_w = 0, g_pu_eq_h = 0;
uint   g_pu_eq_buf[];

//--- virtual chart raster (own pixel buffer, published as a bitmap label) ---
int    g_pu_vc_w = 0, g_pu_vc_h = 0;
uint   g_pu_vc_buf[];
int    g_tele_cellw[5];        // telemetry cell widths, shared by both phases
int    g_tele_x[5];            // telemetry cell origins, shared by both phases
int    g_tele_vfs = 22;        // value font size, decided once
int    g_tele_cfs = 13;        // caption font size, decided once

int    g_pu_vc_drawn = 0;      // bars rendered on the last rebuild
int    g_pu_vc_first = 0;      // newest bar in the raster (CHART_SHIFT aware)
double g_pu_vc_hi = 0.0, g_pu_vc_lo = 0.0;
int    g_pu_vc_bat = 0;        // bars-per-pixel bucket count used for LOD
datetime g_pu_vc_last_bar = 0; // newest bar time at last rebuild
int    g_pu_vc_last_w = -1, g_pu_vc_last_h = -1;

//==================================================================
// 2b. RESOURCE REGISTRY
//==================================================================
// Every ResourceCreate() owner must call ResourceFree(). Nothing reclaims
// them, so a resize loop would otherwise leak one raster per rebuild.
void PU_RegRes(string res)
  {
   if(g_pu_res_n < 255) g_pu_res_list[g_pu_res_n++] = res;
  }

//==================================================================
// 3. COLOUR MATH
//==================================================================
//--- MQL4 colour literals are stored as 0x00BBGGRR, so R is the LOW byte
int PU_R(color c) { return((int)((c >>  0) & 0xFF)); }
int PU_G(color c) { return((int)((c >>  8) & 0xFF)); }
int PU_B(color c) { return((int)((c >> 16) & 0xFF)); }

color PU_RGB(int r,int g,int b)
  {
   if(r < 0) r = 0;  if(r > 255) r = 255;
   if(g < 0) g = 0;  if(g > 255) g = 255;
   if(b < 0) b = 0;  if(b > 255) b = 255;
   return((color)(((uint)r) | (((uint)g) << 8) | (((uint)b) << 16)));
  }

color PU_Tone2(color tone,double t)
  {
   //--- t=0 -> bright rim light, t=1 -> shadowed underside.
   //--- Derived from one accent colour so a dock button can tint its glyph.
   if(t < 0.0) t = 0.0;
   if(t > 1.0) t = 1.0;
   return(PU_Mix(PU_Mix(tone,C'255,255,255',0.55),PU_Mix(tone,C'0,0,0',0.50),t));
  }

color PU_Mix(color a,color b,double t)
  {
   if(t <= 0.0) return(a);
   if(t >= 1.0) return(b);
   return(PU_RGB((int)(PU_R(a) + (PU_R(b) - PU_R(a)) * t),
                 (int)(PU_G(a) + (PU_G(b) - PU_G(a)) * t),
                 (int)(PU_B(a) + (PU_B(b) - PU_B(a)) * t)));
  }

color PU_Shade(color c,double f) { return(PU_RGB((int)(PU_R(c) * f),(int)(PU_G(c) * f),(int)(PU_B(c) * f))); }

uint PU_Argb(uchar a,uchar r,uchar g,uchar b)
  { return(((uint)a << 24) | ((uint)r << 16) | ((uint)g << 8) | (uint)b); }

uint PU_ArgbC(color c,uchar a) { return(PU_Argb(a,(uchar)PU_R(c),(uchar)PU_G(c),(uchar)PU_B(c))); }

//==================================================================
// 4. RASTER CANVAS  (same primitives as the design canvas)
//==================================================================
void PU_Alloc(int w,int h)
  {
   g_pu_bw = w;
   g_pu_bh = h;
   if(ArraySize(g_pu_buf) < w * h) ArrayResize(g_pu_buf, w * h);
   for(int i = 0; i < w * h; i++) g_pu_buf[i] = 0;
  }

void PU_Fill(color c)
  {
   uint v = PU_ArgbC(c,255);
   int n = g_pu_bw * g_pu_bh;
   for(int i = 0; i < n; i++) g_pu_buf[i] = v;
  }

void PU_Px(int x,int y,color c)
  {
   if(x < 0 || y < 0 || x >= g_pu_bw || y >= g_pu_bh) return;
   g_pu_buf[y * g_pu_bw + x] = PU_ArgbC(c,255);
  }

void PU_PxRaw(int x,int y,uint v)
  {
   if(x < 0 || y < 0 || x >= g_pu_bw || y >= g_pu_bh) return;
   g_pu_buf[y * g_pu_bw + x] = v;
  }

//--- alpha blend ------------------------------------------------------
void PU_Blend(int x,int y,color c,int a)
  {
   if(x < 0 || y < 0 || x >= g_pu_bw || y >= g_pu_bh) return;
   if(a <= 0) return;
   if(a > 255) a = 255;
   int i = y * g_pu_bw + x;
   uint d = g_pu_buf[i];
   int dr = (int)((d >> 16) & 0xFF), dg = (int)((d >> 8) & 0xFF), db = (int)(d & 0xFF);
   int nr = (PU_R(c) * a + dr * (255 - a)) / 255;
   int ng = (PU_G(c) * a + dg * (255 - a)) / 255;
   int nb = (PU_B(c) * a + db * (255 - a)) / 255;
   g_pu_buf[i] = PU_Argb(255,(uchar)nr,(uchar)ng,(uchar)nb);
  }

//--- additive (screen) light ------------------------------------------
void PU_Add(int x,int y,color c,int a)
  {
   if(x < 0 || y < 0 || x >= g_pu_bw || y >= g_pu_bh) return;
   if(a <= 0) return;
   if(a > 255) a = 255;
   int i = y * g_pu_bw + x;
   uint d = g_pu_buf[i];
   int dr = (int)((d >> 16) & 0xFF), dg = (int)((d >> 8) & 0xFF), db = (int)(d & 0xFF);
   int sr = PU_R(c), sg = PU_G(c), sb = PU_B(c);
   int nr = dr + (int)((sr - dr * sr / 255.0) * a / 255.0);
   int ng = dg + (int)((sg - dg * sg / 255.0) * a / 255.0);
   int nb = db + (int)((sb - db * sb / 255.0) * a / 255.0);
   if(nr > 255) nr = 255;
   if(ng > 255) ng = 255;
   if(nb > 255) nb = 255;
   g_pu_buf[i] = PU_Argb(255,(uchar)nr,(uchar)ng,(uchar)nb);
  }

void PU_HLine(int x0,int x1,int y,color c,int a)
  {
   if(y < 0 || y >= g_pu_bh) return;
   if(x1 < x0) { int t = x0; x0 = x1; x1 = t; }
   if(x0 < 0) x0 = 0;
   if(x1 >= g_pu_bw) x1 = g_pu_bw - 1;
   for(int x = x0; x <= x1; x++) PU_Blend(x,y,c,a);
  }

void PU_VLine(int x,int y0,int y1,color c,int a)
  {
   if(x < 0 || x >= g_pu_bw) return;
   if(y1 < y0) { int t = y0; y0 = y1; y1 = t; }
   if(y0 < 0) y0 = 0;
   if(y1 >= g_pu_bh) y1 = g_pu_bh - 1;
   for(int y = y0; y <= y1; y++) PU_Blend(x,y,c,a);
  }

void PU_AddHLine(int x0,int x1,int y,color c,int a)
  {
   if(y < 0 || y >= g_pu_bh) return;
   if(x1 < x0) { int t = x0; x0 = x1; x1 = t; }
   for(int x = x0; x <= x1; x++) PU_Add(x,y,c,a);
  }

//--- vertical gradient fill -------------------------------------------
void PU_VGrad(int x,int y,int w,int h,color top,color bot)
  {
   if(h < 1) return;
   for(int i = 0; i < h; i++)
     {
      color c = PU_Mix(top,bot,(double)i / (double)(h - 1 > 0 ? h - 1 : 1));
      PU_HLine(x,x + w - 1,y + i,c,255);
     }
  }

//--- rounded rectangle (corner rows only need per-pixel math) ---------
void PU_RRect(int x,int y,int w,int h,int r,color top,color bot,color warm,bool has_warm)
  {
   if(w < 2 || h < 2) return;
   if(r > w / 2) r = w / 2;
   if(r > h / 2) r = h / 2;
   if(r < 0) r = 0;
   for(int yy = 0; yy < h; yy++)
     {
      double t = (h > 1) ? (double)yy / (double)(h - 1) : 0.0;
      color c = PU_Mix(top,bot,t);
      if(has_warm) c = PU_Mix(c,warm,t * t * 0.55);
      int inset = 0;
      if(yy < r)
        {
         double dy = r - yy - 0.5;
         for(int xx = 0; xx < r; xx++)
           {
            double dx = r - xx - 0.5;
            double d = MathSqrt(dx * dx + dy * dy);
            if(d > r) continue;
            int a = (d < r - 1.0) ? 255 : (int)(255.0 * (r - d));
            PU_Blend(x + xx,y + yy,c,a);
           }
         for(int xx = r; xx < w - r; xx++) PU_Px(x + xx,y + yy,c);
         if(yy >= r) { }
        }
      if(yy >= r && yy < h - r)
        {
         PU_HLine(x,x + w - 1,y + yy,c,255);
         continue;
        }
      if(yy >= h - r)
        {
         double dy2 = yy - (h - r) + 0.5;
         for(int xx = w - r; xx < w; xx++)
           {
            double dx2 = xx - (w - r) + 0.5;
            double d2 = MathSqrt(dx2 * dx2 + dy2 * dy2);
            if(d2 > r) continue;
            int a2 = (d2 < r - 1.0) ? 255 : (int)(255.0 * (r - d2));
            PU_Blend(x + xx,y + yy,c,a2);
           }
         for(int xx = r; xx < w - r; xx++) PU_Px(x + xx,y + yy,c);
         for(int xx = 0; xx < r; xx++)
           {
            double dx3 = r - xx - 0.5;
            double d3 = MathSqrt(dx3 * dx3 + dy2 * dy2);
            if(d3 > r) continue;
            int a3 = (d3 < r - 1.0) ? 255 : (int)(255.0 * (r - d3));
            PU_Blend(x + xx,y + yy,c,a3);
           }
        }
     }
  }

//--- anti-aliased rounded 1px outline ---------------------------------
void PU_RFrame(int x,int y,int w,int h,int r,color top,color mid,color bot,int alpha)
  {
   if(w < 2 || h < 2) return;
   if(r > w / 2) r = w / 2;
   if(r > h / 2) r = h / 2;
   if(r < 0) r = 0;
   for(int i = 0; i < w; i++)
     {
      int xx = x + i;
      // top / bottom straight runs
      if(i >= r && i < w - r)
        {
         PU_Blend(xx,y,top,alpha);
         PU_Blend(xx,y + h - 1,mid,alpha);
        }
      // vertical runs
      if(i < 2 || i >= w - 2) continue;
     }
   for(int j = 0; j < h; j++)
     {
      int yy = y + j;
      if(j >= r && j < h - r)
        {
         PU_Blend(x,yy,top,alpha);
         PU_Blend(x + w - 1,yy,bot,alpha);
        }
     }
   if(r <= 0) return;
   // corners: sample one quadrant arc per corner (exact circle, AA by nature)
   for(int q = 0; q < 4; q++)
     {
      int cx = (q == 0 || q == 2) ? x + r : x + w - r - 1;
      int cy = (q < 2) ? y + r : y + h - r - 1;
      double a_start = 3.14159265358979;              // left
      if(q == 1) a_start = 4.71238898038469;          // up
      if(q == 2) a_start = 1.57079632679490;          // down
      if(q == 3) a_start = 0.0;                       // right
      int steps = (r * 12 > 8) ? r * 12 : 9;
      for(int k = 0; k <= steps; k++)
        {
         double ang = a_start + (1.57079632679490 * k) / (double)steps;
         double rr = (double)r;
         int px2 = (int)MathRound(cx + MathCos(ang) * rr);
         int py2 = (int)MathRound(cy + MathSin(ang) * rr);
         PU_Blend(px2,py2,(q < 2) ? top : mid,alpha);
        }
     }
  }

void PU_GlowH(int x0,int x1,int y,color c,int radius,int strength,bool up,bool down)
  {
   for(int r = 1; r <= radius; r++)
     {
      double f = 1.0 - (double)r / (double)(radius + 1);
      int a = (int)(strength * f * f * 1.9);
      if(a <= 1) continue;
      if(up || !down)   PU_AddHLine(x0,x1,y - r,c,a);
      if(down || !up)   PU_AddHLine(x0,x1,y + r,c,a);
     }
  }

//--- square halo ring around a rect (cheap outer bloom) ---------------
void PU_Halo(int x,int y,int w,int h,color c,int a0,int depth)
  {
   for(int k = 1; k <= depth; k++)
     {
      int aa = (int)(a0 * MathPow(1.0 - (double)k / (double)(depth + 1),1.7));
      if(aa <= 0) continue;
      PU_AddHLine(x - k,x + w + k - 1,y - k,c,aa);
      PU_AddHLine(x - k,x + w + k - 1,y + h + k - 1,c,aa);
      for(int yy = y - k + 1; yy < y + h + k - 1; yy++)
        {
         PU_Add(x - k,yy,c,aa);
         PU_Add(x + w + k - 1,yy,c,aa);
        }
     }
  }

//--- blur-free "screen glow" along the bottom rim ---------------------
void PU_BottomRimLight(int x,int y,int w,int h,double bright)
  {
   PU_HLine(x + 6,x + w - 7,y + h - 1,PU_Mix(PU_GOLD_HI,C'255,255,255',0.45),255);
   PU_HLine(x + 6,x + w - 7,y + h - 2,PU_GOLD_HI,(int)(210 * bright));
   PU_GlowH(x + 6,x + w - 8,y + h - 1,C'255,176,56',10,(int)(120 * bright),true,false);
   for(int k = 1; k <= 3; k++)
      PU_AddHLine(x + 6,x + w - 8,y + h - 1 + k,C'255,150,40',(int)(60 * bright * (1.0 - k / 4.0)));
  }

//==================================================================
// 5. SKIN COMPOSERS
//==================================================================
//--- make a rect of the current buffer fully transparent, so the native
//--- candles underneath show through the dashboard ("window in the bezel")
//--- PU_Punch() was removed in BUILD r7. It punched fully transparent
//--- windows into the desk bitmap so the terminal's own candles showed
//--- through the chart bezel. That is what made the dashboard look like it
//--- was "always showing the real chart in the background": the price panel
//--- was a window onto the native chart, not a chart of its own.
//--- The plot is now rasterised by PU_VirtualChart(); nothing in this file
//--- is transparent, so the native chart cannot bleed into any panel.


//--- translucent dark plate behind the in-panel price ruler
void PU_AxisPlate(int x,int y,int w,int h,int fade)
  {
   if(fade < 1) fade = 1;
   for(int i = 0; i < w; i++)
     {
      int a = (int)(240.0 * MathMin(1.0,(double)i / (double)fade));
      for(int j = y; j < y + h; j++)
        {
         if(a > 0) PU_Blend(x + i,j,C'6,8,11',a);
        }
     }
  }

void PU_PanelSkin(int px_,int py_,int pw,int ph,int rad,int rim,int header,double bright,
                  color tint,color hdrTint)
  {
   // 1 - halo
   PU_Halo(px_,py_,pw,ph,PU_GOLD,(int)(16 * bright),7);
   // 2 - body
   PU_RRect(px_,py_,pw,ph,rad,tint,PU_PANEL_B,PU_PANEL_W,true);
   for(int i = 0; i < 4; i++)
      PU_HLine(px_ + 1,px_ + pw - 2,py_ + i,C'34,36,42',40 - i * 8);
   // 3 - inner bevel
   PU_RFrame(px_ + 2,py_ + 2,pw - 4,ph - 4,rad > 2 ? rad - 2 : 2,C'52,56,64',C'28,30,36',C'16,18,22',210);
   for(int i2 = 0; i2 < 2; i2++)
      PU_HLine(px_ + rad,px_ + pw - rad - 1,py_ + 2 + i2,C'140,148,164',30 - i2 * 12);
   // 4 - metallic rim (dark outer + bright inner = 2px metallic read)
   PU_RFrame(px_,py_,pw,ph,rad,PU_Shade(PU_GOLD_D,1.5),PU_Shade(PU_GOLD_D,1.15),
             PU_Shade(PU_GOLD,1.05),255);
   PU_RFrame(px_ + 1,py_ + 1,pw - 2,ph - 2,rad > 1 ? rad - 1 : 1,
             PU_Shade(PU_GOLD_HI,0.92 * bright),PU_Shade(PU_GOLD_L,0.78 * bright),
             PU_GOLD_HI,255);
   // 5 - rim light
   if(rim == 1 || rim == 2) PU_BottomRimLight(px_,py_,pw,ph,bright);
   if(rim == 0 || rim == 2)
     {
      // top whisper: a dim gold gradient that fades from the corners inward
      for(int i3 = 0; i3 < 3; i3++)
         PU_AddHLine(px_ + 8,px_ + pw - 9,py_ + i3,PU_GOLD,(int)(26 * bright) - i3 * 8);
     }
   // 6 - header plate
   if(header > 0)
     {
      int hdr_rad = rad;
      for(int i4 = 0; i4 < header - 1; i4++)
        {
         double t = (header > 2) ? (double)i4 / (double)(header - 2) : 0.0;
         color c = PU_Mix(PU_Mix(tint,hdrTint,0.70),PU_Shade(tint,0.94),t);
         //--- keep the arc clear: start/stop inside the corner radius
         int pad = (i4 < hdr_rad) ? (hdr_rad - i4) : 0;
         int x0 = px_ + 3 + pad, x1 = px_ + pw - 4 - pad;
         if(x0 < x1) PU_HLine(x0,x1,py_ + 3 + i4,c,255);
        }
      PU_HLine(px_ + 4,px_ + pw - 5,py_ + header,C'96,74,34',235);
      PU_HLine(px_ + 4,px_ + pw - 5,py_ + header + 1,C'10,11,13',220);
      PU_AddHLine(px_ + rad,px_ + pw - rad,py_ + header,PU_GOLD,60);
     }
  }

void PU_CardSkin(int px_,int py_,int pw,int ph,int rad,color accent,color top,color bot)
  {
   if(accent != clrNONE) PU_Halo(px_,py_,pw,ph,accent,16,4);
   PU_RRect(px_,py_,pw,ph,rad,top,bot,clrNONE,false);
   PU_RFrame(px_,py_,pw,ph,rad,C'74,79,90',C'50,54,62',C'36,39,45',245);
   for(int i = 0; i < 2; i++)
      PU_HLine(px_ + rad,px_ + pw - rad - 1,py_ + 1 + i,C'150,158,172',22 - i * 9);
   if(accent != clrNONE)
     {
      PU_AddHLine(px_ + 2,px_ + pw - 3,py_ + 1,accent,70);
      PU_AddHLine(px_ + 2,px_ + pw - 3,py_ + ph - 2,accent,40);
     }
  }

void PU_ButtonSkin(int px_,int py_,int pw,int ph,int rad,color base,color glow,bool hover)
  {
   //--- The reference button is a near-black tinted well with a thin, very
   //--- bright coloured frame and a coloured bloom around the glyph. The
   //--- face itself must stay dark or the glyph loses contrast.
   color face  = PU_Shade(base,1.15);
   color faceT = PU_Mix(face,C'0,0,0',0.25);
   color faceB = PU_Mix(face,C'0,0,0',0.72);

   // 1 - outer bloom (screen blend, never claimed as a real blur)
   PU_Halo(px_,py_,pw,ph,glow,hover ? 54 : 34,7);
   // 2 - face
   PU_RRect(px_,py_,pw,ph,rad,faceT,faceB,clrNONE,false);
   // 3 - top gloss ribbon (half the face, very low alpha)
   int gh = ph / 2;
   if(gh < 3) gh = 3;
   for(int i = 0; i < gh; i++)
     {
      double t = (double)i / (double)(gh > 1 ? gh - 1 : 1);
      PU_HLine(px_ + rad,px_ + pw - rad - 1,py_ + 1 + i,C'255,255,255',
               (int)(26 * (1.0 - t) * (hover ? 1.5 : 1.0)));
     }
   // 4 - frame: bright outer, darker inner bevel
   PU_RFrame(px_,py_,pw,ph,rad,PU_Mix(glow,C'255,255,255',0.35),
             PU_Shade(glow,0.85),PU_Shade(glow,0.70),hover ? 255 : 226);
   PU_RFrame(px_ + 1,py_ + 1,pw - 2,ph - 2,rad > 1 ? rad - 1 : 1,
             PU_Mix(glow,C'0,0,0',0.55),PU_Mix(glow,C'0,0,0',0.72),
             PU_Mix(glow,C'0,0,0',0.60),150);
   // 5 - bottom rim light + top accent
   PU_AddHLine(px_ + rad,px_ + pw - rad,py_ + ph - 1,glow,hover ? 170 : 110);
   PU_AddHLine(px_ + rad,px_ + pw - rad,py_,glow,hover ? 90 : 55);
  }

void PU_ChipSkin(int px_,int py_,int pw,int ph,int rad,bool selected)
  {
   if(selected)
     {
      PU_RRect(px_,py_,pw,ph,rad,C'110,84,32',C'56,38,10',clrNONE,false);
      int hh = ph / 2;
      if(hh < 2) hh = 2;
      PU_RRect(px_ + 1,py_ + 1,pw - 2,hh,rad > 1 ? rad - 1 : 1,C'162,124,46',C'110,84,32',clrNONE,false);
      PU_RFrame(px_,py_,pw,ph,rad,C'255,226,140',PU_GOLD_L,PU_Shade(PU_GOLD_D,1.2),255);
      PU_AddHLine(px_ + rad,px_ + pw - rad,py_ + ph - 1,PU_GOLD_HI,120);
      PU_AddHLine(px_ + rad,px_ + pw - rad,py_,PU_GOLD_HI,80);
     }
   else
     {
      PU_RRect(px_,py_,pw,ph,rad,C'36,39,46',C'18,20,24',clrNONE,false);
      PU_RFrame(px_,py_,pw,ph,rad,C'86,91,101',C'56,60,68',C'38,41,47',235);
      PU_AddHLine(px_ + rad,px_ + pw - rad,py_ + 1,C'150,158,172',26);
     }
  }

//==================================================================
// 6. ICON PRIMITIVES  (x,y,s in canvas pixels)
//==================================================================
void I_Dot(int cx,int cy,int r,color col)
  {
   for(int k = 2; k < r + 2; k++)
     {
      int a = 30 / (k - 1);
      for(int i = 0; i < 360; i += 6)
        {
         double ang = i * 3.14159265358979 / 180.0;
         PU_Blend((int)(cx + MathCos(ang) * (r + k)),(int)(cy + MathSin(ang) * (r + k)),col,a);
        }
     }
   for(int yy = -r; yy <= r; yy++)
      for(int xx = -r; xx <= r; xx++)
         if(xx * xx + yy * yy <= r * r) PU_Blend(cx + xx,cy + yy,col,255);
   PU_Blend(cx - r / 2,cy - r / 2,PU_Mix(col,C'255,255,255',0.5),200);
  }


void I_GoldBars(int x,int y,int s,color tone)
  {
   int bw = (int)(s * 0.34); if(bw < 5) bw = 5;
   int bh = (int)(s * 0.12); if(bh < 3) bh = 3;
   int dp = (int)(s * 0.14); if(dp < 3) dp = 3;
   for(int b = 0; b < 3; b++)
     {
      int cx = x + s / 2;
      int cy = y + bh / 2 + 1;
      if(b == 1) { cx = x + (int)(s * 0.22); cy = y + (int)(s * 0.50); }
      if(b == 2) { cx = x + (int)(s * 0.78); cy = y + (int)(s * 0.50); }
      int d2 = (b == 0) ? dp : (int)(dp * 1.15);
      for(int i = 0; i < bh; i++)
        {
         double t = (bh > 1) ? (double)i / (double)(bh - 1) : 0;
         color c = PU_Mix(PU_Tone2(tone,0.0),PU_GOLD,t * 0.85);
         int ww = bw - (int)(i * 0.18);
         PU_HLine(cx - ww / 2,cx + ww / 2,cy + i,c,255);
        }
      for(int i2 = 0; i2 < d2; i2++)
        {
         double t2 = (d2 > 1) ? (double)i2 / (double)(d2 - 1) : 0;
         color c2 = PU_Mix(tone,PU_GOLD_D,t2);
         int ex = (int)(i2 * 0.24);
         PU_HLine(cx - bw / 2 - ex,cx + bw / 2 + ex,cy + bh + i2,c2,255);
        }
      PU_HLine(cx - bw / 2 + 1,cx + bw / 2 - 1,cy,C'255,252,224',255);
     }
  }


void I_Table(int x,int y,int s,color tone)
  {
   for(int r = 0; r < 3; r++)
     {
      int yy = y + 2 + r * ((s - 3) / 3 > 3 ? (s - 3) / 3 : 4);
      PU_HLine(x + 1,x + s - 2,yy,PU_Tone2(tone,0.10 + r * 0.16),255);
      for(int q = 1; q < 3; q++)
         PU_VLine(x + 1 + q * (s - 3) / 3,yy - (s / 5 > 2 ? s / 5 : 2),yy,
                  PU_Tone2(tone,0.55),235);
     }
  }


void I_Shield(int x,int y,int s,color tone)
  {
   int cx = x + s / 2;
   int top = y + 1;
   int hh = (int)(s * 0.86); if(hh < 8) hh = 8;
   int half = (int)(s * 0.42);
   for(int i = 0; i < hh; i++)
     {
      double t = (double)i / (double)(hh - 1);
      int ww = half;
      if(t >= 0.52) ww = (int)(half * MathPow(1.0 - (t - 0.52) / 0.48,0.85));
      if(i < 2) ww = (int)(half * (0.62 + 0.38 * (i / 2.0)));
      color c = PU_Tone2(tone,t * 0.9);
      PU_HLine(cx - ww,cx + ww,top + i,c,255);
      PU_Blend(cx - ww,top + i,C'255,250,216',150);
     }
   int bw = (int)(s * 0.11); if(bw < 2) bw = 2;
   PU_VLine(cx,top + (int)(hh * 0.24),top + (int)(hh * 0.56),C'28,20,6',bw);
   PU_HLine(cx - bw / 2,cx + bw / 2,top + (int)(hh * 0.66),C'28,20,6',bw);
  }


void I_Wallet(int x,int y,int s,color tone)
  {
   int w = (int)(s * 0.86); if(w < 6) w = 6;
   int hh = (int)(s * 0.62); if(hh < 5) hh = 5;
   int ox = x + (s - w) / 2, oy = y + (s - hh) / 2;
   for(int i = 0; i < hh; i++)
     {
      double t = (hh > 1) ? (double)i / (double)(hh - 1) : 0;
      PU_HLine(ox,ox + w,oy + i,PU_Tone2(tone,t * 0.8),255);
     }
   PU_HLine(ox,ox + w,oy,PU_Tone2(tone,0.0),255);
   PU_HLine(ox,ox + w,oy + hh - 1,PU_Shade(PU_GOLD_DD,1.3),255);
   int cw = (int)(w * 0.30); if(cw < 3) cw = 3;
   int chh = (int)(hh * 0.42); if(chh < 3) chh = 3;
   for(int i2 = 0; i2 < chh; i2++)
      PU_HLine(ox + w - cw,ox + w - 1,oy + hh / 2 - chh / 2 + i2,
               PU_Mix(tone,PU_GOLD_D,(double)i2 / (double)chh),255);
   PU_HLine(ox + w - cw,ox + w - 1,oy + hh / 2 - chh / 2,PU_Tone2(tone,0.0),255);
  }


void I_Gear(int x,int y,int s,color tone)
  {
   double half = s / 2.0;
   double r_out = s * 0.48, r_in = s * 0.30;
   for(int yy = 0; yy < s; yy++)
      for(int xx = 0; xx < s; xx++)
        {
         double dx = xx + 0.5 - half, dy = yy + 0.5 - half;
         double d = MathSqrt(dx * dx + dy * dy);
         double ang = (dy >= 0.0) ? MathArccos(dx / (d > 0.0000001 ? d : 0.0000001))
                                  : -MathArccos(dx / (d > 0.0000001 ? d : 0.0000001));
         double tooth = MathPow(MathCos(ang * 8.0) * 0.5 + 0.5,1.6);
         double rr = r_in + (r_out - r_in) * (0.30 + 0.70 * tooth);
         if(d <= rr)
           {
            if(d < r_out * 0.30) continue;
            PU_Blend(x + xx,y + yy,PU_Tone2(tone,MathPow(d / r_out,1.4)),255);
           }
        }
  }


void I_Trophy(int x,int y,int s,color tone)
  {
   int cx = x + s / 2;
   int bw = (int)(s * 0.56);
   int top = y + (int)(s * 0.06);
   int hh = (int)(s * 0.40);
   for(int i = 0; i < hh; i++)
     {
      double t = (hh > 1) ? (double)i / (double)(hh - 1) : 0;
      int ww = (int)(bw / 2 * (1.0 - t * 0.42));
      PU_HLine(cx - ww,cx + ww,top + i,PU_Tone2(tone,t),255);
     }
   PU_HLine(cx - bw / 2,cx + bw / 2,top,C'255,250,220',255);
   for(int side = -1; side <= 1; side += 2)
     {
      int hx = cx + side * (bw / 2);
      for(int i2 = 0; i2 < (int)(s * 0.16); i2++)
        {
         PU_Blend(hx + side * (1 + i2 / 3),top + (int)(s * 0.08) + i2,PU_GOLD,255);
         PU_Blend(hx + side * (1 + i2 / 3),top + (int)(s * 0.22) - i2,PU_GOLD,255);
        }
     }
   PU_VLine(cx,top + hh,y + (int)(s * 0.68),tone,2);
   for(int i3 = 0; i3 < (int)(s * 0.09); i3++)
     {
      int ww2 = (int)(s * 0.20 - i3 * 0.5);
      PU_HLine(cx - ww2,cx + ww2,y + (int)(s * 0.68) + i3,PU_Mix(tone,PU_GOLD_D,i3 / 6.0),255);
     }
  }

void I_CloseX(int x,int y,int s,color col)
  {
   int n = s; if(n < 3) n = 3;
   for(int i = 0; i < n; i++)
     {
      PU_Blend(x + i,y + i,col,235);
      PU_Blend(x + i,y + i + 1,col,150);
      PU_Blend(x + n - 1 - i,y + i,col,235);
      PU_Blend(x + n - 1 - i,y + i + 1,col,150);
     }
  }

void I_Check(int x,int y,int s,color col)
  {
   int n = s; if(n < 4) n = 4;
   for(int i = 0; i < (int)(n * 0.55); i++)
     {
      int xx = x + (int)(n * 0.30) + i;
      int yy = y + (int)(n * 0.62) - (int)(i * 1.15);
      PU_Blend(xx,yy,col,255);
      PU_Blend(xx,yy + 1,col,210);
     }
   for(int i2 = 0; i2 < (int)(n * 0.34); i2++)
     {
      PU_Blend(x + i2,y + (int)(n * 0.34) + i2,col,255);
      PU_Blend(x + i2,y + (int)(n * 0.34) + i2 + 1,col,210);
     }
  }

void I_Dash(int x,int y,int s)
  {
   int h = s / 4; if(h < 1) h = 1;
   PU_HLine(x - h,x + h,y,C'120,130,145',235);
  }

void I_Bars(int x,int y,int s,color col,int n)
  {
   int bw = s / (n * 2 + 1); if(bw < 2) bw = 2;
   for(int i = 0; i < n; i++)
     {
      int hh = (int)(s * (0.34 + 0.20 * i));
      int bx = x + i * (bw + (bw / 2 > 1 ? bw / 2 : 1));
      for(int k = 0; k < hh; k++)
         PU_HLine(bx,bx + bw - 1,y + s - 1 - k,
                  PU_Mix(col,PU_Shade(col,0.5),(double)k / (double)(hh > 1 ? hh : 1)),255);
     }
  }

void I_Clock(int x,int y,int s,color col)
  {
   double cx = x + s / 2.0, cy = y + s / 2.0, r = s / 2.0 - 1;
   for(int i = 0; i < 720; i++)
     {
      double a = i * 3.14159265358979 / 360.0;
      PU_Blend((int)(cx + MathCos(a) * r),(int)(cy + MathSin(a) * r),col,255);
      PU_Blend((int)(cx + MathCos(a) * (r - 1)),(int)(cy + MathSin(a) * (r - 1)),col,190);
     }
   PU_VLine((int)cx,(int)(cy - r * 0.52),(int)cy,col,255);
   PU_HLine((int)cx,(int)(cx + r * 0.55),(int)cy,col,255);
  }

void I_Calendar(int x,int y,int s,color col)
  {
   PU_RFrame(x + 1,y + 2,s - 2,s - 3,2,col,PU_Shade(col,0.8),PU_Shade(col,0.65),255);
   PU_HLine(x + 2,x + s - 3,y + 2,col,235);
   PU_HLine(x + 2,x + s - 3,y + 3,PU_Shade(col,0.8),235);
   PU_HLine(x + 2,x + s - 3,y + (int)(s * 0.34),PU_Shade(col,0.9),235);
   for(int i = 0; i < 2; i++) PU_VLine(x + 3 + i * (s - 7),y,y + 3,col,255);
  }

void I_Globe(int x,int y,int s,color col)
  {
   double cx = x + s / 2.0, cy = y + s / 2.0, r = s / 2.0 - 1;
   for(int i = 0; i < 720; i++)
     {
      double a = i * 3.14159265358979 / 360.0;
      PU_Blend((int)(cx + MathCos(a) * r),(int)(cy + MathSin(a) * r),col,255);
      PU_Blend((int)(cx + MathCos(a) * (r - 1)),(int)(cy + MathSin(a) * (r - 1)),col,170);
     }
   PU_HLine((int)(cx - r * 0.92),(int)(cx + r * 0.92),(int)cy,col,200);
   PU_VLine((int)cx,(int)(cy - r * 0.95),(int)(cy + r * 0.95),col,170);
   for(int k = 0; k < 360; k += 2)
     {
      double a2 = k * 3.14159265358979 / 180.0;
      PU_Blend((int)(cx + MathCos(a2) * r * 0.55),(int)(cy + MathSin(a2) * r),col,120);
     }
  }

void I_Hourglass(int x,int y,int s,color col)
  {
   int cx = x + s / 2;
   PU_HLine(cx - s / 3,cx + s / 3,y + 1,col,255);
   PU_HLine(cx - s / 3,cx + s / 3,y + s - 2,col,255);
   for(int i = 2; i < s - 2; i++)
     {
      double t = (double)(i - 2) / (double)((s - 5) > 0 ? (s - 5) : 1);
      int ww = (int)((s / 3) * (1.0 - MathAbs(t * 2.0 - 1.0)));
      if(ww >= 0) PU_HLine(cx - ww,cx + ww,y + i,col,215);
     }
  }

void I_Search(int x,int y,int s,color col)
  {
   double cx = x + s * 0.42, cy = y + s * 0.42, r = s * 0.30;
   for(int i = 0; i < 720; i++)
     {
      double a = i * 3.14159265358979 / 360.0;
      PU_Blend((int)(cx + MathCos(a) * r),(int)(cy + MathSin(a) * r),col,255);
      PU_Blend((int)(cx + MathCos(a) * (r - 1)),(int)(cy + MathSin(a) * (r - 1)),col,180);
     }
   for(int i2 = 0; i2 < (int)(s * 0.44); i2++)
     {
      PU_Blend((int)(cx + r * 0.75 + i2 * 0.75),(int)(cy + r * 0.75 + i2 * 0.75),col,255);
      PU_Blend((int)(cx + r * 0.75 + i2 * 0.75) + 1,(int)(cy + r * 0.75 + i2 * 0.75),col,255);
     }
  }

void I_Expand(int x,int y,int s,color col)
  {
   //--- four corner brackets with a clear gap: reads as "full screen" even
   //--- at a 12 px box, where the old overlapping-lines version looked like
   //--- a single chevron.
   int g = s / 3; if(g < 3) g = 3;          // arm length
   int pad = (s - g) / 2;                   // gap in the middle
   if(pad < 2) pad = 2;
   int x2 = x + s - 1, y2 = y + s - 1;
   for(int t = 0; t < 2; t++)               // 2 px thick arms
     {
      //--- top-left
      PU_HLine(x,x + g - 1,y + t,col,255);
      PU_VLine(x + t,y,y + g - 1,col,255);
      //--- top-right
      PU_HLine(x2 - g + 1,x2,y + t,col,255);
      PU_VLine(x2 - t,y,y + g - 1,col,255);
      //--- bottom-left
      PU_HLine(x,x + g - 1,y2 - t,col,255);
      PU_VLine(x + t,y2 - g + 1,y2,col,255);
      //--- bottom-right
      PU_HLine(x2 - g + 1,x2,y2 - t,col,255);
      PU_VLine(x2 - t,y2 - g + 1,y2,col,255);
     }
  }


void I_Grid(int x,int y,int s,color tone)
  {
   int cell = (s - 2) / 4; if(cell < 2) cell = 2;
   for(int r = 0; r < 4; r++)
      for(int q = 0; q < 4; q++)
         if((r + q) % 2 == 0)
           {
            int bx = x + 1 + q * cell, by = y + 1 + r * cell;
            PU_HLine(bx,bx + cell - 2,by,PU_GOLD,255);
            PU_HLine(bx,bx + cell - 2,by + 1,PU_Shade(tone,0.75),255);
           }
  }

void I_Orders(int x,int y,int s,color col)
  {
   PU_RFrame(x + 2,y + 2,s - 4,s - 4,1,col,PU_Shade(col,0.8),PU_Shade(col,0.7),235);
   for(int i = 0; i < 3; i++)
      PU_HLine(x + 5,x + s - 6,y + 5 + i * ((s - 10) / 3 > 2 ? (s - 10) / 3 : 3),col,235);
  }

void I_Swings(int x,int y,int s,color col)
  {
   int px_[5] = {10,32,52,70,92};
   int py_[5] = {72,44,60,26,44};
   int lx = 0, ly = 0;
   for(int p = 0; p < 5; p++)
     {
      int cx = x + px_[p] * s / 100;
      int cy = y + py_[p] * s / 100;
      if(p > 0)
        {
         int steps = MathMax(MathAbs(cx - lx),MathAbs(cy - ly)) * 2 + 1;
         for(int i = 0; i <= steps; i++)
           {
            int xx = lx + (cx - lx) * i / steps;
            int yy = ly + (cy - ly) * i / steps;
            PU_Blend(xx,yy,col,255);
            PU_Blend(xx + 1,yy,col,200);
           }
        }
      lx = cx; ly = cy;
     }
  }

void I_HighLow(int x,int y,int s,color col)
  {
   int hs[4] = {46,74,56,90};
   int bw = (s - 6) / 5; if(bw < 2) bw = 2;
   for(int i = 0; i < 4; i++)
     {
      int bx = x + 2 + i * (bw + (bw / 2 > 1 ? bw / 2 : 1));
      int hh = (int)(s * hs[i] / 100.0);
      int top = y + s - 2 - hh;
      for(int k = 0; k < hh; k++)
         PU_HLine(bx,bx + bw - 1,top + k,
                  PU_Mix(col,PU_Shade(col,0.55),(double)k / (double)(hh > 1 ? hh : 1)),255);
     }
  }

void I_Nav(int x,int y,int s,color col,int kind)
  {
   if(kind == 0)
     {
      PU_VLine(x,y + 1,y + s - 2,col,255);
      for(int i = 0; i < (s - 3) / 2; i++)
        {
         PU_HLine(x + 2 + i,x + s - 2 - i,y + s / 2 - i,col,255);
         PU_HLine(x + 2 + i,x + s - 2 - i,y + s / 2 + i,col,255);
        }
     }
   else if(kind == 2)
     {
      PU_VLine(x + s - 1,y + 1,y + s - 2,col,255);
      for(int i2 = 0; i2 < (s - 3) / 2; i2++)
        {
         PU_HLine(x + 1 + i2,x + s - 3 - i2,y + s / 2 - i2,col,255);
         PU_HLine(x + 1 + i2,x + s - 3 - i2,y + s / 2 + i2,col,255);
        }
     }
   else
     {
      for(int i3 = 0; i3 < (int)(s * 0.72); i3++)
        {
         double t = (double)i3 / (double)((int)(s * 0.72) > 1 ? (int)(s * 0.72) : 1);
         int ww = (int)((1.0 - MathAbs(t * 2.0 - 1.0)) * s * 0.34);
         PU_HLine(x + 2,x + 2 + ww,y + 1 + i3,col,255);
        }
     }
  }

void I_BigX(int x,int y,int s,color col)
  {
   int th = s / 5; if(th < 2) th = 2;
   for(int i = 0; i < s - 2; i++)
      for(int k = 0; k < th; k++)
        {
         PU_Blend(x + 1 + i,y + 1 + i + k - th / 2,col,255);
         PU_Blend(x + s - 2 - i,y + 1 + i + k - th / 2,col,255);
        }
  }

void I_Cart(int x,int y,int s,color col)
  {
   double u = s / 22.0;
   PU_VLine((int)(x + 1 * u),(int)(y + 2 * u),(int)(y + 6 * u),col,2);
   PU_HLine((int)(x + 1 * u),(int)(x + 4 * u),(int)(y + 2 * u),col,2);
   int nb = (int)(11 * u);
   for(int i = 0; i < nb; i++)
     {
      int yy = (int)(y + 6 * u + i);
      PU_HLine((int)(x + 4 * u),(int)(x + 20 * u - i * 0.35 * u),yy,col,255);
     }
   PU_HLine((int)(x + 4 * u),(int)(x + 20 * u),(int)(y + 6 * u),
            PU_Mix(col,C'255,255,255',0.4),255);
   int ribs[3] = {7,11,15};
   for(int q = 0; q < 3; q++)
      PU_VLine((int)(x + ribs[q] * u),(int)(y + 8 * u),(int)(y + 13 * u),PU_Shade(col,0.55),220);
   PU_HLine((int)(x + 5 * u),(int)(x + 19 * u),(int)(y + 15 * u),PU_Shade(col,0.75),255);
   int wx[2] = {8,17};
   for(int w = 0; w < 2; w++)
      for(int yy2 = -2; yy2 <= 2; yy2++)
         for(int xx2 = -2; xx2 <= 2; xx2++)
            if(xx2 * xx2 + yy2 * yy2 <= 4)
               PU_Blend((int)(x + wx[w] * u + xx2),(int)(y + 18 * u + yy2),col,255);
  }

void I_Trash(int x,int y,int s,color col)
  {
   double u = s / 22.0;
   PU_HLine((int)(x + 3 * u),(int)(x + 19 * u),(int)(y + 5 * u),PU_Mix(col,C'255,255,255',0.30),255);
   PU_HLine((int)(x + 3 * u),(int)(x + 19 * u),(int)(y + 6 * u),PU_Shade(col,0.8),255);
   PU_HLine((int)(x + 8 * u),(int)(x + 14 * u),(int)(y + 2 * u),col,255);
   PU_VLine((int)(x + 8 * u),(int)(y + 2 * u),(int)(y + 4 * u),col,220);
   PU_VLine((int)(x + 14 * u),(int)(y + 2 * u),(int)(y + 4 * u),col,220);
   int nb = (int)(13 * u);
   for(int i = 0; i < nb; i++)
     {
      double t = (double)i / (double)(nb > 1 ? nb : 1);
      int ins = (int)(t * 1.6 * u);
      PU_HLine((int)(x + 4 * u + ins),(int)(x + 18 * u - ins),(int)(y + 7 * u + i),
               PU_Mix(col,PU_Shade(col,0.42),t),255);
     }
   int q3[3] = {8,11,14};
   for(int q = 0; q < 3; q++)
      PU_VLine((int)(x + q3[q] * u),(int)(y + 9 * u),(int)(y + 17 * u),C'26,18,6',200);
  }

void I_Scale(int x,int y,int s,color col)
  {
   double u = s / 22.0;
   int cx = (int)(x + 11 * u);
   PU_VLine(cx,(int)(y + 3 * u),(int)(y + 19 * u),col,2);
   PU_HLine((int)(x + 3 * u),(int)(x + 19 * u),(int)(y + 5 * u),col,2);
   PU_HLine(cx - (int)(3 * u),cx + (int)(3 * u),(int)(y + 19 * u),col,2);
   for(int side = -1; side <= 1; side += 2)
     {
      int px2 = cx + side * (int)(7 * u);
      PU_VLine(px2,(int)(y + 5 * u),(int)(y + 11 * u),col,1);
      PU_HLine(px2 - (int)(3.5 * u),px2 + (int)(3.5 * u),(int)(y + 11 * u),col,255);
      for(int i = 0; i < (int)(2.5 * u); i++)
         PU_HLine(px2 - (int)(3.5 * u) + i,px2 + (int)(3.5 * u) - i,(int)(y + 12 * u) + i,
                  PU_Shade(col,0.75),220);
     }
  }

void I_Trail(int x,int y,int s,color col)
  {
   double u = s / 22.0;
   int ax[5] = {2,7,10,16,20};
   int ay[5] = {18,11,14,6,3};
   int lx = 0, ly = 0;
   for(int p = 0; p < 5; p++)
     {
      int cx = (int)(x + ax[p] * u);
      int cy = (int)(y + ay[p] * u);
      if(p > 0)
        {
         int steps = MathMax(MathAbs(cx - lx),MathAbs(cy - ly)) * 2 + 1;
         for(int i = 0; i <= steps; i++)
           {
            int xx = lx + (cx - lx) * i / steps;
            int yy = ly + (cy - ly) * i / steps;
            PU_Blend(xx,yy,col,255);
            PU_Blend(xx,yy + 1,col,220);
           }
        }
      lx = cx; ly = cy;
     }
   for(int i2 = 0; i2 < (int)(4 * u); i2++)
     {
      PU_HLine((int)(x + 19 * u - i2),(int)(x + 21 * u),(int)(y + 3 * u) + i2,col,255);
      PU_HLine((int)(x + 19 * u - i2),(int)(x + 21 * u),(int)(y + 3 * u) - i2,col,255);
     }
  }

void I_Pause(int x,int y,int s,color col)
  {
   double u = s / 22.0;
   for(int k = 0; k < 2; k++)
     {
      int bx = (int)(x + (6 + k * 6) * u);
      int nb = (int)(13 * u);
      for(int i = 0; i < nb; i++)
        {
         double t = (double)i / (double)(nb > 1 ? nb : 1);
         PU_HLine(bx,bx + (int)(3 * u),(int)(y + 4 * u) + i,
                  PU_Mix(PU_Mix(col,C'255,255,255',0.35),PU_Shade(col,0.65),t),255);
        }
     }
  }

void I_Play(int x,int y,int s,color col)
  {
   double u = s / 22.0;
   int nb = (int)(15 * u);
   for(int i = 0; i < nb; i++)
     {
      double t = (double)i / (double)(nb > 1 ? nb : 1);
      int ww = (int)((1.0 - MathAbs(t * 2.0 - 1.0)) * 8 * u);
      PU_HLine((int)(x + 6 * u),(int)(x + 6 * u + ww),(int)(y + 3.5 * u) + i,
               PU_Mix(PU_Mix(col,C'255,255,255',0.30),PU_Shade(col,0.7),t),255);
     }
  }

void I_Power(int x,int y,int s,color col)
  {
   double u = s / 22.0;
   double cx = x + 11 * u, cy = y + 12 * u, r = 7.2 * u;
   for(int i = 0; i < 720; i++)
     {
      double a = i * 3.14159265358979 / 360.0;
      if(a > 4.29 && a < 5.13) continue;
      PU_Blend((int)(cx + MathCos(a) * r),(int)(cy + MathSin(a) * r),col,255);
      PU_Blend((int)(cx + MathCos(a) * (r - 1)),(int)(cy + MathSin(a) * (r - 1)),col,200);
     }
   PU_VLine((int)cx,(int)(y + 2 * u),(int)(y + 10 * u),col,2);
  }


void I_EqIcon(int x,int y,int s,color tone)
  {
   for(int i = 0; i < s - 2; i++)
     {
      double t = (double)i / (double)((s - 3) > 0 ? (s - 3) : 1);
      int ww = (int)((s * 0.34) * t);
      PU_HLine(x + 2,x + 2 + ww,y + s - 2 - i,PU_Tone2(tone,0.35),255);
     }
   int px_[5] = {5,32,55,78,98};
   int py_[5] = {78,58,66,32,18};
   int lx = 0, ly = 0;
   for(int p = 0; p < 5; p++)
     {
      int cx = x + 2 + px_[p] * (s - 4) / 100;
      int cy = y + py_[p] * s / 100;
      if(p > 0)
        {
         int steps = MathMax(MathAbs(cx - lx),MathAbs(cy - ly)) * 2 + 1;
         for(int i = 0; i <= steps; i++)
           {
            int xx = lx + (cx - lx) * i / steps;
            int yy = ly + (cy - ly) * i / steps;
            PU_Blend(xx,yy,tone,255);
            PU_Blend(xx,yy + 1,PU_Tone2(tone,0.55),200);
           }
        }
      lx = cx; ly = cy;
     }
  }


void I_KpiBars(int x,int y,int s,color tone)
  {
   int hs[3] = {46,86,64};
   int bw = s / 5; if(bw < 3) bw = 3;
   for(int i = 0; i < 3; i++)
     {
      int bx = x + i * (bw + (bw / 2 > 2 ? bw / 2 : 2));
      int hh = (int)(s * hs[i] / 100.0);
      int top = y + s - hh;
      for(int k = 0; k < hh; k++)
         PU_HLine(bx,bx + bw - 1,top + k,
                  PU_Tone2(tone,(double)k / (double)(hh > 1 ? hh : 1)),255);
      PU_HLine(bx,bx + bw - 1,top,C'255,248,210',255);
     }
  }


void I_KpiEq(int x,int y,int s,color tone)
  {
   int hs[4] = {34,55,78,62};
   int bw = s / 7; if(bw < 2) bw = 2;
   for(int i = 0; i < 4; i++)
     {
      int bx = x + i * (bw + (bw / 2 > 1 ? bw / 2 : 1));
      int hh = (int)(s * hs[i] / 100.0);
      int top = y + s - hh;
      for(int k = 0; k < hh; k++)
         PU_HLine(bx,bx + bw - 1,top + k,
                  PU_Mix(PU_Mix(PU_PURPLE,C'255,255,255',0.30),PU_Shade(PU_PURPLE,0.55),
                         (double)k / (double)(hh > 1 ? hh : 1)),255);
     }
  }


void I_WinRing(int x,int y,int s,double pct,color tone)
  {
   double cx = x + s / 2.0, cy = y + s / 2.0, r = s / 2.0 - 2;
   for(int i = 0; i < 720; i++)
     {
      double a = i * 3.14159265358979 / 360.0 - 1.57079632679490;
      bool on = ((double)i / 720.0) <= pct;
      color col = on ? PU_GREEN : C'24,52,38';
      for(int k = 0; k < 4; k++)
         PU_Blend((int)(cx + MathCos(a) * (r - k)),(int)(cy + MathSin(a) * (r - k)),col,255);
     }
   int nb = (int)(s * 0.26);
   for(int i2 = 0; i2 < nb; i2++)
     {
      double t = (double)i2 / (double)(nb > 1 ? nb : 1);
      int ww = (int)((1.0 - MathAbs(t * 2.0 - 1.0)) * s * 0.14);
      PU_HLine((int)(cx - s * 0.06),(int)(cx - s * 0.06) + ww,(int)(cy - s * 0.13) + i2,PU_GREEN,255);
     }
  }


void I_Coins(int x,int y,int s,color tone)
  {
   int w = (int)(s * 0.84);
   int hh = (int)(s * 0.18); if(hh < 3) hh = 3;
   for(int i = 0; i < 3; i++)
     {
      int cy = y + s - hh - i * (int)(s * 0.21);
      for(int k = 0; k < hh; k++)
         PU_HLine(x + (s - w) / 2,x + (s - w) / 2 + w,cy + k,
                  PU_Tone2(tone,(double)k / (double)(hh > 1 ? hh : 1)),255);
      PU_HLine(x + (s - w) / 2,x + (s - w) / 2 + w,cy,C'255,250,214',255);
      PU_HLine(x + (s - w) / 2,x + (s - w) / 2 + w,cy + hh - 1,PU_Shade(PU_GOLD_DD,1.4),255);
     }
  }

//--- segmented arc gauge ---------------------------------------------
void I_Gauge(int cx,int cy,int radius,int thick,double pct,color col,int segs)
  {
   double a0 = 2.44346095279206;                 // 140 deg
   double a1 = 6.98131700797732;                 // 400 deg
   double total = a1 - a0;
   double seg = total / (double)segs;
   double gap = 0.30;
   for(int i = 0; i < segs; i++)
     {
      double t0 = a0 + i * seg + seg * gap * 0.5;
      double t1 = a0 + (i + 1) * seg - seg * gap * 0.5;
      bool on = (((double)i + 0.5) / (double)segs) <= pct;
      color base = on ? col : C'38,42,48';
      for(int q = 0; q < 25; q++)
        {
         double a = t0 + (t1 - t0) * q / 24.0;
         for(int k = 0; k < thick; k++)
           {
            double tt = (double)k / (double)(thick > 1 ? thick - 1 : 1);
            double sh2 = 1.0 - tt;
            color c = PU_Mix(PU_Mix(base,C'255,255,255',0.55 * sh2 * sh2),
                             PU_Shade(base,0.55),tt);
            double rr2 = (double)(radius - k);
            PU_Blend((int)(cx + MathCos(a) * rr2),(int)(cy + MathSin(a) * rr2),c,255);
           }
        }
      for(int q2 = 0; q2 < 2; q2++)
        {
         double cap = (q2 == 0) ? t0 : t1;
         for(int k2 = 0; k2 < thick; k2++)
           {
            double rr3 = (double)(radius - thick / 2 - k2);
            PU_Blend((int)(cx + MathCos(cap) * rr3),
                     (int)(cy + MathSin(cap) * rr3),PU_Shade(base,0.8),255);
           }
        }
     }
  }



//==================================================================
// 6b. DEFAULT-TONE OVERLOADS
//     MQL4 has no default arguments. Distinct *arities* are legal
//     overloads, so the 3-argument forms every panel builder uses simply
//     forward the gold tone to the 4-argument glyph.
//==================================================================
void I_GoldBars(int x,int y,int s)          { I_GoldBars(x,y,s,PU_GOLD_L); }
void I_Gear(int x,int y,int s)              { I_Gear(x,y,s,PU_GOLD_L); }
void I_Shield(int x,int y,int s)            { I_Shield(x,y,s,PU_GOLD_L); }
void I_Table(int x,int y,int s)             { I_Table(x,y,s,PU_GOLD_L); }
void I_Wallet(int x,int y,int s)            { I_Wallet(x,y,s,PU_GOLD_L); }
void I_Trophy(int x,int y,int s)            { I_Trophy(x,y,s,PU_GOLD_L); }
void I_EqIcon(int x,int y,int s)            { I_EqIcon(x,y,s,PU_GOLD_L); }
void I_KpiBars(int x,int y,int s)           { I_KpiBars(x,y,s,PU_GOLD_L); }
void I_KpiEq(int x,int y,int s)             { I_KpiEq(x,y,s,PU_GOLD_L); }
void I_Coins(int x,int y,int s)             { I_Coins(x,y,s,PU_GOLD_L); }
void I_Grid(int x,int y,int s)              { I_Grid(x,y,s,PU_GOLD_L); }
void I_WinRing(int x,int y,int s,double pc) { I_WinRing(x,y,s,pc,PU_GOLD_L); }

//==================================================================

//==================================================================
// 7. LAYOUT  (single-scale, mirrors geometry() in tools/gx9_ui.py)
//==================================================================
#define PU_REF_W   1672.0
#define PU_REF_H   941.0
#define PU_REF_R   1657.0
#define PU_REF_B   896.0

void PU_SetRect(int &r[],int x,int y,int w,int h)
  {
   r[0] = x; r[1] = y; r[2] = w; r[3] = h;
  }

//--- rects stored as rows of a 2-D array cannot be passed as arrays in
//--- MQL4, so they are assigned element-wise through scalar references.
void PU_Set4(int &x,int &y,int &w,int &h,int vx,int vy,int vw,int vh)
  {
   x = vx; y = vy; w = vw; h = vh;
  }

int PU_PriceScaleW()
  {
   //--- the native price scale is hidden (see ApplyPremiumChartFraming), so
   //--- reserving its width only left dead space and shrank every panel.
   //--- The dashboard paints its own ruler inside the chart bezel.
   return(0);
  }

int PU_DateScaleH() { return(IsTesting() ? 6 : 30); }

void PanelGeometry(int W,int H,double &s)
  {
   int ps = PU_PriceScaleW();
   int ds = PU_DateScaleH();
   double sw = (double)(W - ps) / PU_REF_R;
   double sh = (double)(H - ds) / PU_REF_B;
   s = MathMin(sw,sh);
   if(s < 0.50) s = 0.50;
   if(s > 1.45) s = 1.45;
   g_pu_s = s;

   int left_w  = (int)MathRound(470 * s);
   int axis_w  = (int)MathRound(66 * s);   // in-bezel price ruler
   g_pu_axis_w = axis_w;
   int brand_y = (int)MathRound(11 * s);
   int right_edge = (int)MathRound(PU_REF_R * s);

   //--- The design is 1657x896 at s=1. On a window whose aspect ratio is
   //--- squarer than the design, the WIDTH binds and the scaled content is
   //--- shorter than the chart, leaving dead space under the dashboard.
   //--- The bottom row (command bar + dock) is therefore anchored to the
   //--- chart bottom, and the three tall columns (strategies, chart, equity)
   //--- stretch to meet it - exactly the "one bottom line" behaviour.
   int bottom_y = H - ds - (int)MathRound(11 * s);      // shared bottom line
   int dock_hh  = (int)MathRound(113 * s);
   int dock_y   = bottom_y - dock_hh;
   int cmd_hh   = (int)MathRound(65 * s);
   int cmd_y    = dock_y - (int)MathRound(5 * s) - cmd_hh;
   int tall_bottom = dock_y + dock_hh;

   //--- left column, reference vertical rhythm
   PU_SetRect(L_brand,(int)MathRound(12 * s),brand_y,left_w,(int)MathRound(74 * s));
   PU_SetRect(L_account,(int)MathRound(12 * s),(int)MathRound(94 * s),left_w,(int)MathRound(150 * s));
   PU_SetRect(L_risk,(int)MathRound(12 * s),(int)MathRound(252 * s),left_w,(int)MathRound(150 * s));
   PU_SetRect(L_trades,(int)MathRound(12 * s),(int)MathRound(410 * s),left_w,(int)MathRound(110 * s));
   PU_SetRect(L_strat,(int)MathRound(12 * s),(int)MathRound(527 * s),left_w,
              tall_bottom - (int)MathRound(527 * s));

   //--- right column, right aligned to the price scale
   int pakpi_w = (int)MathRound(460 * s);
   PU_SetRect(L_pahead,right_edge - pakpi_w,(int)MathRound(11 * s),pakpi_w,(int)MathRound(53 * s));
   PU_SetRect(L_pakpi,right_edge - pakpi_w,(int)MathRound(72 * s),pakpi_w,(int)MathRound(126 * s));
   PU_SetRect(L_paperf,right_edge - pakpi_w,(int)MathRound(208 * s),pakpi_w,(int)MathRound(270 * s));
   PU_SetRect(L_paeq,right_edge - pakpi_w,(int)MathRound(485 * s),pakpi_w,
              tall_bottom - (int)MathRound(485 * s));

   //--- center column fills the remaining width
   int cx = (int)MathRound(12 * s) + left_w + (int)MathRound(9 * s);
   int cw = L_pahead[0] - (int)MathRound(9 * s) - cx;
   if(cw < (int)(400 * s)) cw = (int)(400 * s);
   PU_SetRect(L_tele,cx,(int)MathRound(11 * s),cw,(int)MathRound(74 * s));
   PU_SetRect(L_chart,cx,(int)MathRound(90 * s),cw,0);
   PU_SetRect(L_cmd,cx,cmd_y,cw,cmd_hh);
   PU_SetRect(L_dock,cx,dock_y,cw,dock_hh);

   L_chart[3] = (L_cmd[1] - (int)MathRound(5 * s)) - L_chart[1];
   if(L_chart[3] < (int)(200 * s)) L_chart[3] = (int)(200 * s);

   //--- every button rect is final from here on: (re)build the invisible
   //--- click targets to match. Doing it here means a window resize can never
   //--- leave a hotspot floating over the wrong pixel.
   PU_SyncHotspots();

   int hdr = (int)MathRound(40 * s);
   int axw = (int)MathRound(62 * s);       // room for the in-bezel ruler
   PU_SetRect(L_plot,L_chart[0] + (int)MathRound(12 * s),L_chart[1] + hdr + (int)MathRound(10 * s),
              L_chart[2] - (int)MathRound(24 * s) - axw,
              L_chart[3] - hdr - (int)MathRound(40 * s) - (int)MathRound(10 * s));
   if(L_plot[3] < 40) L_plot[3] = 40;
   //--- the native price scale is parked exactly in this strip
   PU_SetRect(L_axis,L_plot[0] + L_plot[2],L_plot[1],axw,L_plot[3]);
   g_pu_axis_w = axw;

   //--- command bar children: proportions of the bar width so the row can
   //--- never overflow at any window size
   int hh = (int)MathRound(40 * s);
   int by = L_cmd[1] + (L_cmd[3] - hh) / 2;
   int w_narrow = (int)MathRound(L_cmd[2] * 0.0640);
   int w_wide   = (int)MathRound(L_cmd[2] * 0.0695);
   int w_tool   = (int)MathRound(L_cmd[2] * 0.0730);
   int w_nav    = (int)MathRound(L_cmd[2] * 0.0470);
   int agap     = (int)MathRound(L_cmd[2] * 0.0072);
   int x = L_cmd[0] + (int)MathRound(9 * s);
   //--- the tool cluster takes whatever the chips and the nav leave free,
   //--- so no caption can ever slide under the navigation buttons
   int nx_pin = L_cmd[0] + L_cmd[2] - (int)MathRound(9 * s) - (3 * w_nav + 2 * agap)
                - (int)MathRound(9 * s);
   int fit_w = (nx_pin - (x + 7 * (w_narrow + agap) + (int)MathRound(12 * s)) - 3 * agap) / 4;
   if(fit_w < (int)MathRound(40 * s)) fit_w = (int)MathRound(40 * s);
   if(w_tool > fit_w) w_tool = fit_w;
   for(int i = 0; i < PU_TF_N; i++)
     {
      int w = (StringLen(PU_TF[i]) < 3) ? w_narrow : w_wide;
      PU_Set4(L_tf_chip[i][0],L_tf_chip[i][1],L_tf_chip[i][2],L_tf_chip[i][3],x,by,w,hh);
      x += w + agap;
     }
   x += (int)MathRound(6 * s);
   for(int t = 0; t < PU_TOOL_N; t++)
     {
      PU_Set4(L_tool[t][0],L_tool[t][1],L_tool[t][2],L_tool[t][3],x,by,w_tool,hh);
      x += w_tool + agap;
     }
   int nx = L_cmd[0] + L_cmd[2] - (int)MathRound(9 * s) - (3 * w_nav + 2 * agap);
   for(int n = 0; n < PU_NAV_N; n++)
     {
      PU_Set4(L_nav[n][0],L_nav[n][1],L_nav[n][2],L_nav[n][3],nx,by,w_nav,hh);
      nx += w_nav + agap;
     }

   //--- chart header controls (right to left)
   int bx = L_chart[0] + L_chart[2] - (int)MathRound(14 * s);
   int bw = (int)MathRound(32 * s);
   int hy2 = L_chart[1] + (int)MathRound(8 * s);
   int bh2 = (int)MathRound(24 * s);
   bx -= bw + (int)MathRound(6 * s); PU_SetRect(L_gear,bx,hy2,bw,bh2);
   //--- r8: Find and Full-screen removed. Give them empty rects so nothing can
   //--- hit-test into the space they used to occupy.
   PU_SetRect(L_expand,0,0,0,0);
   PU_SetRect(L_zoom,0,0,0,0);
   int rw = (int)MathRound(92 * s);
   bx -= rw + (int)MathRound(9 * s); PU_SetRect(L_replay,bx,hy2,rw,bh2);

   //--- dock children
   int gap = (int)MathRound(8 * s);
   int dx = L_dock[0] + (int)MathRound(9 * s);
   int dh = L_dock[3] - (int)MathRound(18 * s);
   int dy = L_dock[1] + (int)MathRound(9 * s);
   int inner = L_dock[2] - (int)MathRound(18 * s) - gap * (PU_DOCK_N - 1);
   int dbw = inner / PU_DOCK_N;              // integer division: floor, never over
   if(dbw < (int)(34 * s)) dbw = (int)(34 * s);
   for(int d = 0; d < PU_DOCK_N; d++)
     {
      PU_Set4(L_dock_btn[d][0],L_dock_btn[d][1],L_dock_btn[d][2],L_dock_btn[d][3],
              dx + d * (dbw + gap),dy,dbw,dh);
     }

   //--- profit analyser chips
   int chip_h = (int)MathRound(28 * s);
   int chip_y = L_pahead[1] + (int)MathRound(12 * s);
   int chip_w[4] = {46,56,36,36};
   int tot = 0;
   for(int c = 0; c < PU_PA_CHIPS; c++)
     {
      L_pa_chip[c][2] = (int)MathRound(chip_w[c] * s);
      L_pa_chip[c][3] = chip_h;
      L_pa_chip[c][1] = chip_y;
      tot += L_pa_chip[c][2] + (int)MathRound(5 * s);
     }
   int cxp = L_pahead[0] + L_pahead[2] - (int)MathRound(12 * s) - tot;
   for(int c2 = 0; c2 < PU_PA_CHIPS; c2++)
     {
      L_pa_chip[c2][0] = cxp;
      cxp += L_pa_chip[c2][2] + (int)MathRound(5 * s);
     }

   //--- equity buttons
   int eb_h = (int)MathRound(34 * s);
   int eb_y = L_paeq[1] + L_paeq[3] - (int)MathRound(48 * s);
   int eb_w = (int)MathRound(122 * s);
   int ex = L_paeq[0] + (int)MathRound(14 * s);
   for(int e = 0; e < PU_EQ_BTNS; e++)
     {
      PU_Set4(L_eq_btn[e][0],L_eq_btn[e][1],L_eq_btn[e][2],L_eq_btn[e][3],ex,eb_y,eb_w,eb_h);
      ex += eb_w + (int)MathRound(9 * s);
     }
   PU_SetRect(L_eq_expand,L_paeq[0] + L_paeq[2] - (int)MathRound(11 * s) - eb_h,
              eb_y,eb_h,eb_h);

   //--- close affordances
   int cs = (int)MathRound(10 * s);
   PU_SetRect(L_close_risk,L_risk[0] + L_risk[2] - (int)MathRound(24 * s),
              L_risk[1] + (int)MathRound(14 * s),cs,cs);
   PU_SetRect(L_close_trades,L_trades[0] + L_trades[2] - (int)MathRound(24 * s),
              L_trades[1] + (int)MathRound(14 * s),cs,cs);
  }

//==================================================================
// 8. BITMAP OBJECT HELPER
//==================================================================
bool PU_Publish(string name,int x,int y,int w,int h)
  {
   if(w < 1 || h < 1) return(false);
   string res = PU_RES + name;
   if(!ResourceCreate(res,g_pu_buf,(uint)g_pu_bw,(uint)g_pu_bh,0,0,
                      (uint)g_pu_bw,COLOR_FORMAT_ARGB_NORMALIZE))
      return(false);
   PU_RegRes(res);
   if(ObjectFind(0,name) < 0)
     {
      ObjectCreate(0,name,OBJ_BITMAP_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_BACK,false);
      //--- BUILD r12: back to NON-selectable. Selecting a bitmap makes it
      //--- DRAGGABLE, which is exactly what "the icons displace when I click"
      //--- was: a drag was moving the panel off its origin. It also swallowed
      //--- chart zoom/scroll, because the terminal routed the wheel and the
      //--- drag to the object instead of the chart.
      //--- Clicks are now delivered by dedicated OBJ_BUTTON hit targets
      //--- created in PU_SyncHotspots(), which fire OBJECT_CLICK natively and
      //--- leave the chart's own mouse handling untouched.
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,name,OBJPROP_ZORDER,10);
   ObjectSetString(0,name,OBJPROP_BMPFILE,0,res);
   ObjectSetString(0,name,OBJPROP_BMPFILE,1,res);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,h);
   return(true);
  }

void PU_Panel(string name,int &r[],int rad,int rim,int header,double bright,color tint,color hdrTint)
  {
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],rad,rim,header,bright,tint,hdrTint);
   PU_Publish(PU_PFX + name,r[0],r[1],r[2],r[3]);
  }

//==================================================================
// 9. TEXT HELPERS (OBJ_LABEL)
//==================================================================
void PU_Txt(string key,string text,int x,int y,color clr,int fs,bool bold,string font)
  {
   string nm = PU_PFX + "t_" + key;
   if(ObjectFind(0,nm) < 0)
     {
      ObjectCreate(0,nm,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_BACK,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);  // not draggable
      ObjectSetInteger(0,nm,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,nm,OBJPROP_ZORDER,50);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,y);
   ObjectSetString(0,nm,OBJPROP_TEXT,text);
   ObjectSetString(0,nm,OBJPROP_FONT,font);
   ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,PU_Pt(fs));   // design px -> points
   ObjectSetInteger(0,nm,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
  }

void PU_TxtA(string key,string text,int x,int y,color clr,int fs,bool bold,
             string font,ENUM_ANCHOR_POINT anchor)
  {
   string nm = PU_PFX + "t_" + key;
   PU_Txt(key,text,x,y,clr,fs,bold,font);
   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,anchor);
  }

void PU_GoldTxtFit(string key,string text,int x,int y,int fs,int maxw)
  {
   int got = PU_FitSize(text,fs,maxw,PU_FONT_B);
   PU_Txt(key + "_sh",text,x + 1,y + 1,PU_GOLD_SH,got,true,PU_FONT_B);
   PU_Txt(key,text,x,y,PU_GOLD_TXT,got,true,PU_FONT_B);
  }

void PU_GoldTxt(string key,string text,int x,int y,int fs)
  {
   // metallic caption: warm shadow pass + bright gold face
   PU_Txt(key + "_sh",text,x + 1,y + 1,PU_GOLD_SH,fs,true,PU_FONT_B);
   PU_Txt(key,text,x,y,PU_GOLD_TXT,fs,true,PU_FONT_B);
  }

//--- MQL4 sets OBJPROP_FONTSIZE in POINTS, not pixels: at the 96 DPI every
//--- terminal runs at, a glyph cell is fs*1.333 px tall. Widths below were
//--- calibrated against a live chart (a monospace digit occupies ~0.60 em,
//--- Segoe UI averages ~0.53 em, SemiBold ~0.56 em). Estimating with a single
//--- 0.58 factor for every font made the telemetry collide with itself.
double PU_EmW(string font)
  {
   if(font == PU_MONO)   return(0.600);
   if(font == PU_FONT_B) return(0.560);
   return(0.530);
  }

//--- text width in DESIGN PIXELS (the unit the layout is authored in)
int PU_TextW(string text,int px_size,string font)
  {
   return((int)(StringLen(text) * (double)px_size * PU_EmW(font)));
  }

//--- convert a design-space pixel size into the point size the terminal wants
int PU_Pt(double px_size)
  {
   int fs = (int)MathRound(px_size * 0.75);
   return(fs < 5 ? 5 : fs);
  }

int PU_FitSize(string text,int fs,int maxw,string font)
  {
   if(maxw <= 0 || StringLen(text) == 0) return(fs);
   int guard = 0;
   while(PU_TextW(text,fs,font) > maxw && fs > 5 && guard < 40)
     {
      fs--;
      guard++;
     }
   return(fs);
  }


int PU_FitSizeFloor(string text,int fs,int maxw,string font,int floor_fs)
  {
   int guard = 0;
   while(PU_TextW(text,fs,font) > maxw && fs > floor_fs && guard < 40)
     {
      fs--;
      guard++;
     }
   return(fs);
  }

void PU_TxtFit(string key,string text,int x,int y,color clr,int fs,int maxw,
               bool bold,string font,ENUM_ANCHOR_POINT anchor)
  {
   PU_TxtA(key,text,x,y,clr,PU_FitSize(text,fs,maxw,font),bold,font,anchor);
  }

//--- fit without going below a legible floor; reports true if it still spills
bool PU_TxtFitFloor(string key,string text,int x,int y,color clr,int fs,int maxw,
                    int floor_fs,bool bold,string font,ENUM_ANCHOR_POINT anchor)
  {
   int got = PU_FitSizeFloor(text,fs,maxw,font,floor_fs);
   PU_TxtA(key,text,x,y,clr,got,bold,font,anchor);
   return(PU_TextW(text,got,font) <= maxw);
  }

//--- split a caption into two balanced words-in-lines (2 lines max)
void PU_SplitCaption(string text,string &l1,string &l2)
  {
   l1 = text;
   l2 = "";
   int sp = -1;
   //--- prefer the space nearest the middle so both halves look even
   int best = -1;
   for(int i = 1; i < StringLen(text); i++)
     {
      if(StringSubstr(text,i,1) != " ") continue;
      int diff = MathAbs(i - StringLen(text) / 2);
      if(best < 0 || diff < best) { best = diff; sp = i; }
     }
   if(sp > 0)
     {
      l1 = StringSubstr(text,0,sp);
      l2 = StringSubstr(text,sp + 1);
     }
  }

//==================================================================
// 10. RENDER: STATIC SKINS
//==================================================================
string PU_PD()
  {
   MqlDateTime d;
   TimeToStruct(TimeCurrent(),d);
   return(StringFormat("%04d.%02d.%02d",d.year,d.mon,d.day));
  }

string PU_Session()
  {
   MqlDateTime d;
   TimeToStruct(TimeCurrent(),d);
   if(d.hour >= 0  && d.hour < 7)  return("Asia");
   if(d.hour >= 7  && d.hour < 12) return("London");
   if(d.hour >= 12 && d.hour < 16) return("Overlap");
   if(d.hour >= 16 && d.hour < 21) return("New York");
   return("Quiet");
  }

void PU_DrawBrand(double s)
  {
   int r[4];
   ArrayCopy(r,L_brand);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(12 * s),1,0,1.25,PU_PANEL_T,PU_PANEL_T);
   I_GoldBars((int)(14 * s),(int)(8 * s),(int)(50 * s));
   // live pill (state colours are painted in the data pass)
   int pw = (int)MathRound(74 * s), ph = (int)MathRound(27 * s);
   int pxv = r[2] - (int)MathRound(15 * s) - pw;
   int pyv = (r[3] - ph) / 2;
   bool halted = (m_daily_halted || m_total_halted);
   color stc = halted ? PU_RED : (g_trading_stopped ? PU_RED : (m_user_paused ? PU_AMBER : PU_GREEN));
   PU_RRect(pxv,pyv,pw,ph,(int)MathRound(13 * s),PU_Mix(stc,C'0,0,0',0.80),PU_Mix(stc,C'0,0,0',0.88),clrNONE,false);
   PU_RFrame(pxv,pyv,pw,ph,(int)MathRound(13 * s),PU_Shade(stc,1.1),stc,PU_Shade(stc,0.55),240);
   PU_AddHLine(pxv + 6,pxv + pw - 7,pyv + ph - 1,stc,70);
   I_Bars(pxv + (int)(11 * s),pyv + (int)(7 * s),(int)(13 * s),stc,4);
   PU_Publish(PU_PFX + "brand",r[0],r[1],r[2],r[3]);

   int fst = (int)MathRound(25 * s); if(fst < 12) fst = 12;
   PU_GoldTxt("brandTitle","Gold X9",r[0] + (int)(69 * s),r[1] + (int)(6 * s),fst);
   int fss = (int)MathRound(13 * s); if(fss < 8) fss = 8;
   PU_Txt("brandSub","Multi-Strategy EA v5.44",r[0] + (int)(71 * s),
          r[1] + (int)(38 * s),PU_TXT,fss,false,PU_FONT);

   int fps = (int)MathRound(12.5 * s); if(fps < 7) fps = 7;
   string stt = halted ? "HALTED" : (g_trading_stopped ? "STOPPED" : (m_user_paused ? "PAUSED" : "Active"));
   PU_TxtA("brandLive",stt,r[0] + pxv + (int)(30 * s),r[1] + pyv + ph / 2,stc,fps,true,PU_FONT,ANCHOR_LEFT_UPPER);
  }

void PU_HeadPlate(string name,int &r[],int hdrPx,double s,string iconKey,string title,
                  double bright,int titlePt,color tint,color hdrTint,bool closeBtn)
  {
   // one allocation per panel: body, rim, header band, then the icon on top
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(11 * s),2,hdrPx,bright,tint,hdrTint);
   int isz = (int)(22 * s);
   int iy = (hdrPx - isz) / 2;
   if(iconKey == "table")    I_Table((int)(15 * s),iy,isz);
   if(iconKey == "shield")   I_Shield((int)(15 * s),iy,isz);
   if(iconKey == "wallet")   I_Wallet((int)(15 * s),iy,isz);
   if(iconKey == "gear")     I_Gear((int)(15 * s),iy,isz);
   if(iconKey == "trophy")   I_Trophy((int)(15 * s),r[1] == L_pahead[1] ? (int)(13 * s) : iy,isz);
   if(iconKey == "eq")       I_EqIcon((int)(15 * s),iy,(int)(22 * s));
   if(closeBtn) I_CloseX((int)(r[2] - 24 * s),(int)(14 * s),(int)(10 * s),C'168,142,108');
   PU_Publish(PU_PFX + name,r[0],r[1],r[2],r[3]);

   int fs = titlePt; if(fs < 8) fs = 8;
   PU_GoldTxt(name + "T",title,r[0] + (int)(45 * s),r[1] + hdrPx / 2 - (int)(titlePt * 0.72),fs);
  }

void PU_DrawAccount(double s)
  {
   PU_HeadPlate("account",L_account,(int)MathRound(38 * s),s,"table","Account Overview",
                0.98,(int)MathRound(16.5 * s),PU_PANEL_T,C'38,31,18',false);
  }

void PU_DrawRisk(double s)
  {
   int r[4]; ArrayCopy(r,L_risk);
   int hdr = (int)MathRound(38 * s);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(11 * s),2,hdr,0.98,PU_PANEL_T,C'38,31,18');
   I_Shield((int)(15 * s),(int)((hdr - 22 * s) / 2),(int)(22 * s));
   I_CloseX((int)(r[2] - 24 * s),(int)(14 * s),(int)(10 * s),C'168,142,108');
   // gauge wells
   int gy = hdr + (int)(58 * s);
   int gx1 = (int)(78 * s), gx2 = (int)(203 * s);
   int rad = (int)(46 * s);
   I_Gauge(gx1,gy,rad,MathMax(5,(int)(8 * s)),0.0,C'38,42,48',22);
   I_Gauge(gx2,gy,rad,MathMax(5,(int)(8 * s)),0.0,C'38,42,48',22);
   // separators
   PU_VLine((int)(140 * s),hdr + (int)(16 * s),r[3] - (int)(20 * s),C'52,46,34',140);
   PU_VLine((int)(252 * s),hdr + (int)(16 * s),r[3] - (int)(20 * s),C'52,46,34',140);
   PU_Publish(PU_PFX + "risk",r[0],r[1],r[2],r[3]);
   PU_GoldTxt("riskT","Risk Telemetry",r[0] + (int)(45 * s),r[1] + hdr / 2 - (int)(12 * s),(int)MathRound(16.5 * s));
  }

void PU_DrawTrades(double s)
  {
   int r[4]; ArrayCopy(r,L_trades);
   int hdr = (int)MathRound(38 * s);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(11 * s),2,hdr,0.98,PU_PANEL_T,C'38,31,18');
   I_Wallet((int)(15 * s),(int)((hdr - 22 * s) / 2),(int)(22 * s));
   I_CloseX((int)(r[2] - 24 * s),(int)(14 * s),(int)(10 * s),C'168,142,108');
   PU_Publish(PU_PFX + "trades",r[0],r[1],r[2],r[3]);
  }

void PU_DrawStrat(double s)
  {
   int r[4]; ArrayCopy(r,L_strat);
   int hdr = (int)MathRound(38 * s);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(11 * s),2,hdr,1.02,PU_PANEL_T,C'38,31,18');
   I_Gear((int)(15 * s),(int)((hdr - 22 * s) / 2),(int)(22 * s));
   // header separator
   int hy = hdr + (int)(14 * s) + (int)(21 * s);
   PU_HLine((int)(12 * s),r[2] - (int)(13 * s),hy,C'58,54,44',210);
   PU_Publish(PU_PFX + "strat",r[0],r[1],r[2],r[3]);
  }

void PU_DrawTelemetry(double s)
  {
   int r[4]; ArrayCopy(r,L_tele);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(12 * s),2,0,1.05,PU_PANEL_T,PU_PANEL_T);
   //--- icons take their x from the SAME layout the values use, so an icon
   //--- can never end up above the neighbouring column's number
   PU_LayoutTelemetry(s);
   int iw = (int)(17 * s);
   int iy = (int)(15 * s);
   for(int i = 0; i < 5; i++)
     {
      //--- bitmap space: subtract the panel origin from the absolute layout
      int x = g_tele_x[i] - L_tele[0];
      if(i == 0) I_Clock(x,iy,iw,C'200,206,216');
      if(i == 1) I_Calendar(x,iy,iw,C'200,206,216');
      if(i == 2) I_Bars(x,iy,iw,PU_GOLD_L,4);
      if(i == 3) I_Globe(x,iy,iw,C'200,206,216');
      if(i == 4) I_Hourglass(x,iy,iw,C'200,206,216');
      if(i < 4)
        {
         int nx = g_tele_x[i] - L_tele[0] + g_tele_cellw[i] - (int)(9 * s);
         PU_VLine(nx,(int)(16 * s),r[3] - (int)(17 * s),C'80,74,62',170);
         PU_VLine(nx + 1,(int)(16 * s),r[3] - (int)(17 * s),C'13,14,17',170);
        }
     }
   PU_Publish(PU_PFX + "tele",r[0],r[1],r[2],r[3]);
  }

void PU_DrawChart(double s)
  {
   int r[4]; ArrayCopy(r,L_chart);
   int hdr = (int)MathRound(40 * s);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(12 * s),2,hdr,1.45,PU_PANEL_T,C'28,33,44');
   I_GoldBars((int)(15 * s),(int)(8 * s),(int)(24 * s));
   // header buttons
   PU_RRect(L_gear[0] - r[0],L_gear[1] - r[1],L_gear[2],L_gear[3],(int)(5 * s),C'34,37,44',C'20,22,27',clrNONE,false);
   PU_RFrame(L_gear[0] - r[0],L_gear[1] - r[1],L_gear[2],L_gear[3],(int)(5 * s),C'92,97,107',C'58,62,70',C'38,41,47',235);
   //--- BUILD r8: the Find (magnifier) and Full-screen (bracket) buttons were
   //--- removed. Neither is wired to anything on a dashboard that draws its own
   //--- chart, so they were two dead targets inviting clicks. L_zoom and
   //--- L_expand are zeroed in the layout so the hit-testers ignore them.
   PU_RRect(L_replay[0] - r[0],L_replay[1] - r[1],L_replay[2],L_replay[3],(int)(12 * s),C'26,32,31',C'17,20,22',clrNONE,false);
   PU_RFrame(L_replay[0] - r[0],L_replay[1] - r[1],L_replay[2],L_replay[3],(int)(12 * s),C'86,96,92',C'50,58,57',C'34,40,40',235);
   I_Gear(L_gear[0] - r[0] + (int)(8 * s),L_gear[1] - r[1] + (int)(4 * s),(int)(16 * s));
   I_Dot(L_replay[0] - r[0] + (int)(15 * s),L_replay[1] - r[1] + (int)(12 * s),MathMax(3,(int)(5 * s)),PU_GREEN);
   //--- plotting surface: painted, NOT punched. The virtual chart bitmap is
   //--- published on top of this rect, so the terminal's own candles must be
   //--- fully covered - any transparency here leaks the native chart through.
   int px_ = L_plot[0] - r[0], py_ = L_plot[1] - r[1];
   PU_VcFill(px_ + 1,py_ + 1,px_ + L_plot[2] - 2,py_ + L_plot[3] - 2,PU_ArgbC(C'5,7,10',255));
   PU_RFrame(px_,py_,L_plot[2],L_plot[3],(int)(3 * s),C'58,62,70',C'40,43,50',C'28,30,35',255);
   //--- the ruler column between plot and bezel stays a flat, slightly
   //--- lighter strip so the price labels always read cleanly
   for(int ax = px_ + L_plot[2]; ax < px_ + L_plot[2] + (int)(62 * s); ax++)
     {
      if(ax >= r[2] - 2) break;
      for(int ay = py_ + 1; ay < py_ + L_plot[3] - 1; ay++)
         PU_Blend(ax,ay,C'10,12,16',255);
     }
   PU_Publish(PU_PFX + "chart",r[0],r[1],r[2],r[3]);

   // header text
   int fs = (int)MathRound(16 * s);
   PU_Txt("chartSym",Symbol() + " - " + X9PeriodLabel(),r[0] + (int)(46 * s),
          r[1] + hdr / 2 - (int)(10 * s),PU_TXT_HI,fs,true,PU_FONT);
   int x2 = r[0] + (int)(46 * s) + PU_TextW(Symbol() + " - " + X9PeriodLabel(),fs,PU_FONT) + (int)(18 * s);
   //--- the legend must never reach the Replay pill
   int symmax = L_replay[0] - (int)(10 * s) - x2;
   if(symmax < (int)(60 * s)) symmax = (int)(60 * s);
   //--- honest label: this is the live chart, not a simulator. The old
   //--- hardcoded "Gold X9 Simulator" made a working price panel look fake.
   string chart_sub = IsTesting() ? (IsVisualMode() ? "Visual Tester" : "Strategy Tester")
                                  : (IsDemo() ? "Demo Account" : "Live Account");
   PU_TxtFit("chartTitle",chart_sub,x2,r[1] + hdr / 2 - (int)(10 * s),
             PU_TXT,(int)MathRound(15 * s),symmax,false,PU_FONT,ANCHOR_LEFT_UPPER);
   PU_Txt("replayTxt","Replay",L_replay[0] + (int)(27 * s),L_replay[1] + (int)(5 * s),PU_TXT_HI,
          (int)MathRound(13 * s),true,PU_FONT);
  }

void PU_DrawCmdBar(double s)
  {
   int r[4]; ArrayCopy(r,L_cmd);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(12 * s),0,0,0.35,C'19,22,28',C'19,22,28');
   PU_RFrame(1,1,r[2] - 2,r[3] - 2,(int)MathRound(10 * s),C'46,49,57',C'30,32,38',C'22,24,28',245);
   for(int i = 0; i < PU_TF_N; i++)
     {
      int bx = L_tf_chip[i][0] - r[0], by = L_tf_chip[i][1] - r[1];
      PU_ChipSkin(bx,by,L_tf_chip[i][2],L_tf_chip[i][3],(int)(6 * s),
                  PU_TF_PERIOD[i] == Period());
     }
   for(int t = 0; t < PU_TOOL_N; t++)
     {
      int bx2 = L_tool[t][0] - r[0], by2 = L_tool[t][1] - r[1];
      PU_RRect(bx2,by2,L_tool[t][2],L_tool[t][3],(int)(6 * s),C'36,39,46',C'20,22,27',clrNONE,false);
      PU_RFrame(bx2,by2,L_tool[t][2],L_tool[t][3],(int)(6 * s),C'96,101,111',C'58,62,70',C'38,41,47',235);
      int ix = bx2 + (int)(9 * s), iy = by2 + (int)(4 * s), is2 = (int)(16 * s);
      if(t == 0) I_Grid(ix,iy,is2);
      if(t == 1) I_Orders(ix,iy,is2,C'226,230,238');
      if(t == 2) I_Swings(ix,iy,is2,C'226,230,238');
      if(t == 3) I_HighLow(ix,iy,is2,C'226,230,238');
     }
   for(int n = 0; n < PU_NAV_N; n++)
     {
      int bx3 = L_nav[n][0] - r[0], by3 = L_nav[n][1] - r[1];
      PU_RRect(bx3,by3,L_nav[n][2],L_nav[n][3],(int)(6 * s),C'36,39,46',C'20,22,27',clrNONE,false);
      PU_RFrame(bx3,by3,L_nav[n][2],L_nav[n][3],(int)(6 * s),C'100,105,115',C'60,64,72',C'38,41,47',235);
      I_Nav(bx3 + (int)(11 * s),by3 + (int)(12 * s),(int)(16 * s),C'230,234,242',n);
     }
   PU_Publish(PU_PFX + "cmd",r[0],r[1],r[2],r[3]);

   for(int c = 0; c < PU_TF_N; c++)
     {
      int fs = (int)MathRound(13.5 * s);
      PU_TxtA("tf" + IntegerToString(c),PU_TF[c],L_tf_chip[c][0] + L_tf_chip[c][2] / 2,
              L_tf_chip[c][1] + L_tf_chip[c][3] / 2,
              (PU_TF_PERIOD[c] == Period()) ? PU_GOLD_HI : PU_TXT_HI,fs,true,PU_FONT,
              ANCHOR_CENTER);
     }
   for(int tt = 0; tt < PU_TOOL_N; tt++)
      PU_TxtA("tool" + IntegerToString(tt),PU_TOOL_TXT[tt],
              L_tool[tt][0] + L_tool[tt][2] / 2 + (int)(7 * s),
              L_tool[tt][1] + (int)(25 * s),PU_TXT,(int)MathRound(10.5 * s),true,PU_FONT,
              ANCHOR_UPPER);
  }


void PU_DrawPAHead(double s)
  {
   int r[4]; ArrayCopy(r,L_pahead);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(12 * s),2,0,1.0,PU_PANEL_T,PU_PANEL_T);
   I_Trophy((int)(15 * s),(int)(13 * s),(int)(25 * s));
   for(int i = 0; i < PU_PA_CHIPS; i++)
      PU_ChipSkin(L_pa_chip[i][0] - r[0],L_pa_chip[i][1] - r[1],L_pa_chip[i][2],
                  L_pa_chip[i][3],(int)(6 * s),i == g_pu_pa_chip);
   PU_Publish(PU_PFX + "pahead",r[0],r[1],r[2],r[3]);

   //--- the title must stop before the period chips on the right
   int pa_chips_l = L_pa_chip[0][0] - (int)(10 * s);
   int pa_title_w = pa_chips_l - (r[0] + (int)(47 * s));
   if(pa_title_w < (int)(60 * s)) pa_title_w = (int)(60 * s);
   PU_GoldTxtFit("paTitle","Profit Analyzer",r[0] + (int)(47 * s),
                 r[1] + r[3] / 2 - (int)(13 * s),(int)MathRound(18 * s),pa_title_w);
   for(int c = 0; c < PU_PA_CHIPS; c++)
      PU_TxtA("paChip" + IntegerToString(c),PU_PA_CHIP[c],
              L_pa_chip[c][0] + L_pa_chip[c][2] / 2,L_pa_chip[c][1] + (int)(7 * s),
              (c == g_pu_pa_chip) ? PU_GOLD_HI : PU_TXT,(int)MathRound(12.5 * s),true,PU_FONT,
              ANCHOR_UPPER);
  }

void PU_DrawPAKpi(double s)
  {
   int r[4]; ArrayCopy(r,L_pakpi);
   int rad = (int)MathRound(11 * s);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],rad,2,0,0.80,PU_PANEL_T,PU_PANEL_T);
   int n = 4, gap = (int)(7 * s), inset = (int)(8 * s);
   int cw = (r[2] - 2 * inset - gap * (n - 1)) / n;
   int ch = r[3] - 2 * (int)(8 * s);
   color acc[4];                        // assigned: colour literals are not
   acc[0] = C'44,36,18';                // allowed in initialiser lists
   acc[1] = C'10,46,30';
   acc[2] = C'26,24,52';
   acc[3] = C'44,34,18';
   for(int i = 0; i < 4; i++)
     {
      int x = inset + i * (cw + gap);
      int y = (int)(8 * s);
      PU_CardSkin(x,y,cw,ch,(int)MathRound(9 * s),acc[i],
                  PU_Mix(PU_CARD_T,acc[i],0.30),PU_Mix(PU_CARD_B,acc[i],0.18));
      int cxm = x + cw / 2;
      int ay = y + ch - (int)(48 * s);
      if(i == 0) I_KpiBars(cxm - (int)(16 * s),ay,(int)(33 * s));
      if(i == 1) I_WinRing(cxm - (int)(20 * s),ay - (int)(1 * s),(int)(40 * s),0.0);
      if(i == 2) I_KpiEq(cxm - (int)(16 * s),ay,(int)(33 * s));
      if(i == 3) I_Coins(cxm - (int)(19 * s),ay,(int)(38 * s));
     }
   PU_Publish(PU_PFX + "pakpi",r[0],r[1],r[2],r[3]);
  }

void PU_DrawPAPerf(double s)
  {
   int r[4]; ArrayCopy(r,L_paperf);
   int hdr = (int)MathRound(40 * s);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(11 * s),2,hdr,0.95,C'21,23,28',C'38,31,18');
   int hy = (int)(48 * s) + (int)(20 * s);
   PU_HLine((int)(14 * s),r[2] - (int)(15 * s),hy,C'58,54,44',190);
   PU_Publish(PU_PFX + "paperf",r[0],r[1],r[2],r[3]);
  }

void PU_DrawPAEq(double s)
  {
   int r[4]; ArrayCopy(r,L_paeq);
   int hdr = (int)MathRound(38 * s);
   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(12 * s),2,hdr,1.30,PU_PANEL_T,C'32,28,20');
   I_EqIcon((int)(15 * s),(int)(9 * s),(int)(22 * s));
   // plot frame
   int bx = (int)(14 * s);
   int by = hdr + (int)(10 * s);
   int bw = r[2] - (int)(28 * s) - (int)(46 * s);
   int bh = r[3] - hdr - (int)(10 * s) - (int)(74 * s);
   PU_RRect(bx,by,bw,bh,(int)(4 * s),C'9,13,20',C'8,11,17',clrNONE,false);
   PU_RFrame(bx,by,bw,bh,(int)(4 * s),C'52,57,68',C'34,38,46',C'26,29,35',255);
   for(int i = 1; i < 4; i++)
     {
      PU_HLine(bx + 1,bx + bw - 2,by + bh * i / 4,C'28,33,43',255);
      PU_VLine(bx + bw * i / 4,by + 1,by + bh - 2,C'28,33,43',255);
     }
   // period buttons
   for(int e = 0; e < PU_EQ_BTNS; e++)
     {
      int ex = L_eq_btn[e][0] - r[0], ey = L_eq_btn[e][1] - r[1];
      if(e == g_pu_eq_btn)
        {
         PU_RRect(ex,ey,L_eq_btn[e][2],L_eq_btn[e][3],(int)(7 * s),C'104,78,28',C'52,36,8',clrNONE,false);
         PU_RRect(ex + 1,ey + 1,L_eq_btn[e][2] - 2,L_eq_btn[e][3] / 2,(int)(6 * s),C'146,112,40',C'104,78,28',clrNONE,false);
         PU_RFrame(ex,ey,L_eq_btn[e][2],L_eq_btn[e][3],(int)(7 * s),PU_GOLD_HI,PU_GOLD_L,PU_Shade(PU_GOLD_D,1.3),255);
         PU_AddHLine(ex + 6,ex + L_eq_btn[e][2] - 7,ey + L_eq_btn[e][3] - 1,PU_GOLD_HI,90);
        }
      else
        {
         PU_RRect(ex,ey,L_eq_btn[e][2],L_eq_btn[e][3],(int)(7 * s),C'38,41,48',C'21,23,28',clrNONE,false);
         PU_RFrame(ex,ey,L_eq_btn[e][2],L_eq_btn[e][3],(int)(7 * s),C'96,101,111',C'60,64,72',C'38,41,47',240);
        }
     }
   int ex2 = L_eq_expand[0] - r[0], ey2 = L_eq_expand[1] - r[1];
   PU_RRect(ex2,ey2,L_eq_expand[2],L_eq_expand[3],(int)(7 * s),C'38,41,48',C'21,23,28',clrNONE,false);
   PU_RFrame(ex2,ey2,L_eq_expand[2],L_eq_expand[3],(int)(7 * s),C'96,101,111',C'60,64,72',C'38,41,47',240);
   I_Expand(ex2 + (int)(9 * s),ey2 + (int)(9 * s),(int)(16 * s),PU_TXT);
   PU_Publish(PU_PFX + "paeq",r[0],r[1],r[2],r[3]);

   PU_GoldTxt("eqTitle","Equity Curve",r[0] + (int)(43 * s),r[1] + (int)(9 * s),(int)MathRound(17 * s));
   for(int c = 0; c < PU_EQ_BTNS; c++)
      PU_TxtA("eqBtn" + IntegerToString(c),PU_EQ_BTN[c],
              L_eq_btn[c][0] + L_eq_btn[c][2] / 2,L_eq_btn[c][1] + (int)(8 * s),
              (c == g_pu_eq_btn) ? C'255,236,176' : PU_TXT,
              (int)MathRound(14 * s),true,PU_FONT,ANCHOR_UPPER);
  }

//==================================================================
// 11. RENDER: LIVE DATA LAYER
//==================================================================
void PU_TextPass(double s)
  {
   int H_account_hdr = (int)MathRound(38 * s);
   //--- account rows -------------------------------------------------
   int a_hdr = (int)MathRound(38 * s);
   int a_top = L_account[1] + a_hdr + (int)(5 * s);
   int a_h = L_account[3] - a_hdr - (int)(11 * s);
   double a_rh = (double)a_h / 3.0;
   double margin_lvl = (AccountMargin() > 0.0) ? (AccountEquity() / AccountMargin() * 100.0) : 0.0;
   double dd_d = (m_initial_daily_equity > 0.0)
                 ? MathMax(0.0,((m_initial_daily_equity - AccountEquity()) / m_initial_daily_equity) * 100.0) : 0.0;
   double ref_peak = MathMax(m_peak_equity,MathMax(AccountBalance(),AccountEquity()));
   double dd_t = (ref_peak > 0.0) ? MathMax(0.0,((ref_peak - AccountEquity()) / ref_peak) * 100.0) : 0.0;

   int fsA = (int)MathRound(14 * s);
   int fsV = (int)MathRound(14.5 * s);
   string l1[3] = {"Balance","Equity","Free Margin"};
   string l2[3] = {"Margin Level","Daily DD","Total DD"};
   string v1[3], v2[3];
   color c1[3], c2[3];
   v1[0] = PUMoney(AccountBalance());   c1[0] = PU_TXT_HI;
   v1[1] = PUMoney(AccountEquity());    c1[1] = PU_TXT_HI;
   v1[2] = PUMoney(AccountFreeMargin());c1[2] = PU_TXT_HI;
   v2[0] = StringFormat("%.1f%%",margin_lvl); c2[0] = (margin_lvl > 200.0) ? PU_GREEN : PU_AMBER;
   v2[1] = StringFormat("-%.2f%%",dd_d);       c2[1] = PU_RED;
   v2[2] = StringFormat("-%.2f%%",dd_t);       c2[2] = PU_RED;

   for(int i = 0; i < 3; i++)
     {
      int y = a_top + (int)(i * a_rh) + (int)(4 * s);
      PU_TxtFit("aL" + IntegerToString(i),l1[i],L_account[0] + (int)(17 * s),y,PU_TXT,fsA,
                (int)(96 * s),false,PU_FONT,ANCHOR_LEFT_UPPER);
      PU_TxtFit("aV" + IntegerToString(i),v1[i],L_account[0] + (int)(230 * s),y,c1[i],fsV,
                (int)(104 * s),true,PU_MONO,ANCHOR_RIGHT_UPPER);
      PU_TxtFit("aL2" + IntegerToString(i),l2[i],L_account[0] + (int)(256 * s),y,PU_TXT,fsA,
                (int)(98 * s),false,PU_FONT,ANCHOR_LEFT_UPPER);
      PU_TxtFit("aV2" + IntegerToString(i),v2[i],L_account[0] + (int)(452 * s),y,c2[i],fsV,
                (int)(96 * s),true,PU_MONO,ANCHOR_RIGHT_UPPER);
     }

   //--- risk telemetry ----------------------------------------------
   //--- the gauges are drawn from I_Gauge(gx, gy, rad, ...) where gy is the
   //--- CENTRE of the arc, so the value must sit on gy, not above the panel.
   int r_hdr = (int)MathRound(38 * s);
   //--- same origin as PU_DrawRiskGauges(): gy = hdr + 58*s from L_risk[1]
   int gyc   = L_risk[1] + r_hdr + (int)(58 * s);            // arc centre
   int gx1   = L_risk[0] + (int)(78 * s);
   int gx2   = L_risk[0] + (int)(203 * s);
   int gfs   = (int)MathRound(17 * s);
   int lfs   = (int)MathRound(11 * s);
   //--- value above the centre line, caption below it, both inside the arc
   PU_TxtFit("rG1v",StringFormat("%.2f%%",dd_d),gx1,gyc - (int)(14 * s),PU_TXT_HI,gfs,
             (int)(78 * s),true,PU_MONO,ANCHOR_CENTER);
   PU_TxtFit("rG1l","Daily DD",gx1,gyc + (int)(4 * s),PU_TXT,lfs,
             (int)(78 * s),false,PU_FONT,ANCHOR_CENTER);
   PU_TxtFit("rG2v",StringFormat("%.2f%%",dd_t),gx2,gyc - (int)(14 * s),PU_TXT_HI,gfs,
             (int)(78 * s),true,PU_MONO,ANCHOR_CENTER);
   PU_TxtFit("rG2l","Total DD",gx2,gyc + (int)(4 * s),PU_TXT,lfs,
             (int)(78 * s),false,PU_FONT,ANCHOR_CENTER);

   bool safe = (dd_d < InpMaxDailyDDPercent * 0.5 && dd_t < InpMaxTotalDDPercent * 0.5);
   string rstat = (m_daily_halted || m_total_halted) ? "HALT" : (safe ? "SAFE" : "WARN");
   color rcol = (m_daily_halted || m_total_halted) ? PU_RED : (safe ? PU_GREEN : PU_AMBER);
   int ry = L_risk[1] + r_hdr + (int)(16 * s);
   double rrh = (double)(L_risk[3] - r_hdr - (int)(26 * s)) / 3.0;
   string rlbl[3] = {"Risk Status","Max Risk","SL Protection"};
   string rval[3];
   color rvc[3];
   //--- BUILD r10: these three assignments were lost in the r5 rewrite that
   //--- re-anchored the gauges. The array was still declared and still read in
   //--- the loop below, so MetaEditor reported "possible use of uninitialized
   //--- variable 'rvc'" - and at runtime the panel took an array-out-of-range
   //--- fault inside PU_TextPass() and the WHOLE dashboard failed to paint.
   rval[0] = rstat;                                       rvc[0] = rcol;
   rval[1] = StringFormat("%.1f%%",InpMaxDailyDDPercent);  rvc[1] = PU_TXT_HI;
   rval[2] = (InpMaxLossPerTradeUSD > 0.0) ? "ON" : "OFF";
   rvc[2] = (InpMaxLossPerTradeUSD > 0.0) ? PU_GREEN : PU_TXT_DIM;
   int rfs = (int)MathRound(13.5 * s);
   for(int k = 0; k < 3; k++)
     {
      int y2 = ry + (int)(k * rrh);
      PU_TxtFit("rLbl" + IntegerToString(k),rlbl[k],L_risk[0] + (int)(288 * s),y2,PU_TXT,rfs,
                (int)(104 * s),false,PU_FONT,ANCHOR_LEFT_UPPER);
      PU_TxtFit("rVal" + IntegerToString(k),rval[k],L_risk[0] + L_risk[2] - (int)(16 * s),y2,
                rvc[k],rfs,(int)(92 * s),true,PU_FONT,ANCHOR_RIGHT_UPPER);
     }
  }

//==================================================================
// 12. DYNAMIC LAYER: TRADES, STRATEGIES, KPI, PERFORMANCE, EQUITY
//==================================================================
string PUMoney(double v)
  {
   double a = MathAbs(v);
   string sgn = (v < 0.0) ? "-$" : "$";
   if(a >= 1000000.0) return(sgn + DoubleToString(a / 1000000.0,2) + "M");
   if(a >= 100000.0)  return(sgn + DoubleToString(a / 1000.0,1) + "K");
   if(a >= 1000.0)    return(sgn + DoubleToString(a / 1000.0,2) + "K");
   return(sgn + DoubleToString(a,2));
  }

string PUCompact(double v)
  {
   double a = MathAbs(v);
   if(a >= 1000000.0) return(DoubleToString(v / 1000000.0,2) + "M");
   if(a >= 1000.0)    return(DoubleToString(v / 1000.0,1) + "K");
   return(DoubleToString(v,2));
  }

void PU_DrawTradeRows(double s)
  {
   // header
   int hdr = (int)MathRound(38 * s);
   int hy = L_trades[1] + hdr + (int)(12 * s);
   int fs = (int)MathRound(13 * s);
   int cs[7][3];
   cs[0][0] = 18;  cs[0][1] = 96;  // Ticket
   cs[1][0] = 91;  cs[1][1] = 37;  // Type
   cs[2][0] = 133; cs[2][1] = 39;  // Lots
   cs[3][0] = 178; cs[3][1] = 70;  // Open Price
   cs[4][0] = 252; cs[4][1] = 48;  // SL
   cs[5][0] = 305; cs[5][1] = 47;  // TP
   string hd[6] = {"Ticket","Type","Lots","Open Price","SL","TP"};
   for(int c = 0; c < 6; c++)
      PU_TxtFit("trH" + IntegerToString(c),hd[c],L_trades[0] + (int)(cs[c][0] * s),hy,PU_TXT,
                fs,(int)(cs[c][1] * s),false,PU_FONT,ANCHOR_LEFT_UPPER);
   PU_TxtFit("trHP","Profit",L_trades[0] + (int)(454 * s),hy,PU_TXT,fs,(int)(92 * s),
             false,PU_FONT,ANCHOR_RIGHT_UPPER);

   // rows: gather every open/pending order of the EA magic range
   int shown = 0;
   int ry = hy + (int)(27 * s);
   //--- row pitch is derived from the space the panel actually has, so a row
   //--- can never be drawn past the bottom edge of "Open Trades". The fixed
   //--- 26*s step overflowed as soon as the panel was scaled down relative to
   //--- the font, which is what clipped the second row.
   int row_h = (int)(26 * s);
   int row_avail = (L_trades[1] + L_trades[3] - (int)(8 * s)) - ry;
   if(row_avail > 0)
     {
      int fit_h = row_avail / 2;
      if(fit_h < row_h) row_h = fit_h;
     }
   if(row_h < (int)(14 * s)) row_h = (int)(14 * s);
   for(int i = 0; i < OrdersTotal() && shown < 2; i++)
     {
      if(!OrderSelect(i,SELECT_BY_POS,MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol()) continue;
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9) continue;

      int typ = OrderType();
      bool market = (typ <= OP_SELL);
      string tside = (typ == OP_BUY || typ == OP_BUYLIMIT || typ == OP_BUYSTOP) ? "BUY" : "SELL";
      double pl = OrderProfit() + OrderSwap() + OrderCommission();
      int y = ry + shown * row_h;
      string pfx = "tr" + IntegerToString(shown) + "_";
      PU_TxtFit(pfx + "tk","#" + IntegerToString(OrderTicket()),L_trades[0] + (int)(18 * s),y,
                PU_TXT,fs,(int)(76 * s),false,PU_FONT,ANCHOR_LEFT_UPPER);
      PU_TxtFit(pfx + "ty",tside,L_trades[0] + (int)(91 * s),y,
                (tside == "BUY") ? PU_GREEN : PU_RED,fs,(int)(37 * s),true,PU_FONT,ANCHOR_LEFT_UPPER);
      PU_TxtFit(pfx + "lt",DoubleToString(OrderLots(),2),L_trades[0] + (int)(133 * s),y,
                PU_TXT_HI,fs,(int)(39 * s),false,PU_MONO,ANCHOR_LEFT_UPPER);
      PU_TxtFit(pfx + "op",DoubleToString(OrderOpenPrice(),Digits),L_trades[0] + (int)(178 * s),y,
                PU_TXT_HI,fs,(int)(70 * s),false,PU_MONO,ANCHOR_LEFT_UPPER);
      PU_TxtFit(pfx + "sl",(OrderStopLoss() > 0.0) ? DoubleToString(OrderStopLoss(),Digits) : "--",
                L_trades[0] + (int)(252 * s),y,PU_TXT_HI,fs,(int)(48 * s),false,PU_MONO,ANCHOR_LEFT_UPPER);
      PU_TxtFit(pfx + "tp",(OrderTakeProfit() > 0.0) ? DoubleToString(OrderTakeProfit(),Digits) : "--",
                L_trades[0] + (int)(305 * s),y,PU_TXT_HI,fs,(int)(47 * s),false,PU_MONO,ANCHOR_LEFT_UPPER);
      color pcl = (pl > 0.001) ? PU_GREEN : ((pl < -0.001) ? PU_RED : PU_TXT);
      string ptxt = (market) ? ((pl >= 0.0 ? "+" : "-") + DoubleToString(MathAbs(pl),2)) : "--";
      PU_TxtFit(pfx + "pl",ptxt,L_trades[0] + (int)(454 * s),y,pcl,fs,(int)(92 * s),true,
                PU_MONO,ANCHOR_RIGHT_UPPER);
      shown++;
     }
   for(int k = shown; k < 2; k++)
      for(int f = 0; f < 7; f++)
         ObjectDelete(0,PU_PFX + "t_tr" + IntegerToString(k) + "_" + IntegerToString(f));

   int frs = (int)MathRound(18 * s);
   string cnt = "Open Trades (" + IntegerToString(shown) + ")";
   //--- stop before the close affordance
   int tr_title_r = L_trades[0] + L_trades[2] - (int)(34 * s);
   int tr_title_w = tr_title_r - (L_trades[0] + (int)(45 * s));
   if(tr_title_w < (int)(60 * s)) tr_title_w = (int)(60 * s);
   PU_GoldTxtFit("tradesT",cnt,L_trades[0] + (int)(45 * s),
                 L_trades[1] + hdr / 2 - (int)(12 * s),frs,tr_title_w);
  }

void PU_DrawStrategyRows(double s)
  {
   int hdr = (int)MathRound(38 * s);
   int hy = L_strat[1] + hdr + (int)(14 * s);
   int fs = (int)MathRound(13.5 * s);
   // header cells
   int hx[9] = {20,58,104,154,194,222,336,396,456};
   string hn[9] = {"#","TF","Pending","Buy","Sell","Entry","SL","TP","Status"};
   for(int c = 0; c < 9; c++)
     {
      ENUM_ANCHOR_POINT an = ANCHOR_LEFT_UPPER;
      if(c <= 4) an = ANCHOR_UPPER;
      else if(c >= 6) an = ANCHOR_RIGHT_UPPER;
      //--- Status sits on the panel's right edge, exactly like its values
      int hxp = (c == 8) ? (L_strat[0] + L_strat[2] - (int)(14 * s))
                         : (L_strat[0] + (int)(hx[c] * s));
      PU_TxtA("stH" + IntegerToString(c),hn[c],hxp,hy,
              PU_TXT,fs,false,PU_FONT,an);
     }

   int ry = hy + (int)(33 * s);
   double avail = (double)(L_strat[3] - (int)(10 * s) - (ry - L_strat[1]));
   //--- cap the row pitch: on a tall window the panel grows but the row
   //--- content does not, so stretching to fill left huge ragged gaps
   double pitch_max = 34.0 * s;
   double pitch = avail / 9.0;
   if(pitch > pitch_max) pitch = pitch_max;
   //--- centre the block of rows vertically inside the panel
   ry = ry + (int)((avail - pitch * 9.0) / 2.0);
   int rfs = (int)MathRound(13 * s);
   int rowx[9] = {20,58,104,154,194,222,336,396,456};
   for(int i = 0; i < 9; i++)
     {
      int sid = m_strategies[i].id;
      string tf = TFToString(m_strategies[i].tf);
      bool active = m_strategies[i].active;
      int magic = InpMagicNumber + sid;
      bool has_buy = false, has_sell = false, has_pend = false;
      double entry = 0.0, sl = 0.0, tp = 0.0;
      double pl = 0.0;
      for(int o = 0; o < OrdersTotal(); o++)
        {
         if(!OrderSelect(o,SELECT_BY_POS,MODE_TRADES)) continue;
         if(OrderSymbol() != Symbol() || OrderMagicNumber() != magic) continue;
         int ty = OrderType();
         if(ty == OP_BUY || ty == OP_SELL)
           {
            if(ty == OP_BUY) has_buy = true; else has_sell = true;
            entry = OrderOpenPrice(); sl = OrderStopLoss(); tp = OrderTakeProfit();
            pl += OrderProfit() + OrderSwap() + OrderCommission();
           }
         else
           {
            has_pend = true;
            if(entry <= 0.0) { entry = OrderOpenPrice(); sl = OrderStopLoss(); tp = OrderTakeProfit(); }
           }
        }
      int ty0 = (int)(ry + i * pitch + pitch * 0.25);
      string pfx = "sr" + IntegerToString(i) + "_";

      PU_TxtA(pfx + "n",IntegerToString(sid),L_strat[0] + (int)(rowx[0] * s),ty0,PU_TXT_HI,rfs,true,PU_MONO,ANCHOR_UPPER);
      PU_TxtA(pfx + "tf",tf,L_strat[0] + (int)(rowx[1] * s),ty0,PU_TXT_HI,rfs,true,PU_FONT,ANCHOR_UPPER);

      // marks: "v" when set, "-" when clear (no unicode dependency)
      PU_TxtA(pfx + "p",has_pend ? "v" : "-",L_strat[0] + (int)(rowx[2] * s),ty0,
              has_pend ? PU_GREEN : PU_TXT_DIM,rfs,true,PU_FONT,ANCHOR_UPPER);
      PU_TxtA(pfx + "b",has_buy ? "v" : "-",L_strat[0] + (int)(rowx[3] * s),ty0,
              has_buy ? PU_GREEN : PU_TXT_DIM,rfs,true,PU_FONT,ANCHOR_UPPER);
      PU_TxtA(pfx + "s",has_sell ? "v" : "-",L_strat[0] + (int)(rowx[4] * s),ty0,
              has_sell ? PU_AMBER : PU_TXT_DIM,rfs,true,PU_FONT,ANCHOR_UPPER);

      PU_TxtFit(pfx + "e",(entry > 0.0) ? DoubleToString(entry,Digits) : "--",
                L_strat[0] + (int)(rowx[5] * s),ty0,PU_TXT_HI,rfs,(int)(55 * s),false,PU_MONO,ANCHOR_LEFT_UPPER);
      PU_TxtFit(pfx + "sl",(sl > 0.0) ? DoubleToString(sl,Digits) : "--",
                L_strat[0] + (int)(rowx[6] * s),ty0,PU_TXT_HI,rfs,(int)(56 * s),false,PU_MONO,ANCHOR_RIGHT_UPPER);
      PU_TxtFit(pfx + "tp",(tp > 0.0) ? DoubleToString(tp,Digits) : "--",
                L_strat[0] + (int)(rowx[7] * s),ty0,PU_TXT_HI,rfs,(int)(56 * s),false,PU_MONO,ANCHOR_RIGHT_UPPER);

      string stat;
      color scol;
      if(!active)        { stat = "OFF";  scol = PU_TXT_DIM; }
      else if(has_buy || has_sell) { stat = (pl >= 0.0) ? "+" + DoubleToString(pl,2) : DoubleToString(pl,2);
                                     scol = (pl >= 0.0) ? PU_GREEN : PU_RED; }
      else if(has_pend)  { stat = "PEND"; scol = PU_AMBER; }
      else               { stat = "OK";   scol = PU_GREEN; }
      PU_TxtFit(pfx + "st",stat,L_strat[0] + L_strat[2] - (int)(14 * s),ty0,scol,rfs,
                (int)(52 * s),true,(has_buy || has_sell) ? PU_MONO : PU_FONT,ANCHOR_RIGHT_UPPER);

     }
  }

void PU_DrawKpiValues(double s)
  {
   int r[4]; ArrayCopy(r,L_pakpi);
   int n = 4, gap = (int)(7 * s), inset = (int)(8 * s);
   int cw = (r[2] - 2 * inset - gap * (n - 1)) / n;
   int ch = r[3] - 2 * (int)(8 * s);
   // real closed-trade statistics (all-time, EA magic range)
   double gp, gl;
   int wins, losses;
   GetAllTimeStats(gp,gl,wins,losses);
   double net = gp - gl;
   int trades = wins + losses;
   double wr = (trades > 0) ? (100.0 * wins / trades) : 0.0;
   double pf = (gl > 0.0000001) ? (gp / gl) : 0.0;

   string lbl[4] = {"Total Trades","Win Rate","Profit Factor","Net Profit"};
   string val[4];
   color vc[4];
   //--- a zero-trade account has NO win rate, NO profit factor and NO net
   //--- profit. Printing "0.0%" / "0.00" / "+$0.00" reads as a broken metric,
   //--- so show an em-dash placeholder until there is history to average.
   bool has = (trades > 0);
   val[0] = IntegerToString(trades);
   val[1] = has ? StringFormat("%.1f%%",wr) : "--";
   val[2] = has ? StringFormat("%.2f",pf)   : "--";
   val[3] = has ? ((net >= 0.0 ? "+" : "") + PUMoney(net)) : "--";
   vc[0] = has ? PU_TXT_HI : PU_TXT_DIM;
   vc[1] = has ? PU_GREEN  : PU_TXT_DIM;
   vc[2] = has ? PU_TXT_HI : PU_TXT_DIM;
   vc[3] = has ? ((net >= 0.0) ? PU_GREEN : PU_RED) : PU_TXT_DIM;

   for(int i = 0; i < 4; i++)
     {
      int x = r[0] + inset + i * (cw + gap);
      int y = r[1] + (int)(8 * s);
      PU_TxtFit("kpL" + IntegerToString(i),lbl[i],x + cw / 2,y + (int)(12 * s),PU_TXT,
                (int)MathRound(12.5 * s),(int)(cw - 8 * s),false,PU_FONT,ANCHOR_UPPER);
      PU_TxtFit("kpV" + IntegerToString(i),val[i],x + cw / 2,y + (int)(33 * s),vc[i],
                (int)MathRound(19 * s),(int)(cw - 12 * s),true,PU_MONO,ANCHOR_UPPER);
     }
  }

void PU_DrawPerfTable(double s)
  {
   BuildPeriodStats(false);
   int r[4]; ArrayCopy(r,L_paperf);
   PU_GoldTxt("perfT","Recent Performance",r[0] + (int)(16 * s),
              r[1] + (int)(12 * s),(int)MathRound(15 * s));
   int hy = r[1] + (int)(48 * s);
   int fs = (int)MathRound(13.5 * s);
   int PW = r[2];
   int hx[6];
   hx[0] = 18; hx[1] = 152; hx[2] = 216; hx[3] = 288; hx[4] = 386;
   hx[5] = 442;                 // design units; r[2] is already pixels
   string hn[6] = {"Period","Trades","Wins","Losses","Profit","Win %"};
   for(int c = 0; c < 6; c++)
     {
      ENUM_ANCHOR_POINT an = (c == 0) ? ANCHOR_LEFT_UPPER : ANCHOR_RIGHT_UPPER;
      int mw = (c == 0) ? (int)(72 * s) : (int)(62 * s);
      int hxp = (c == 5) ? (r[0] + PW - (int)(18 * s)) : (r[0] + (int)(hx[c] * s));
      PU_TxtFit("pfH" + IntegerToString(c),hn[c],hxp,hy,PU_TXT,fs,mw,
                false,PU_FONT,an);
     }
   int ry = hy + (int)(28 * s);
   double rh = (double)(r[3] - (int)(10 * s) - (ry - r[1])) / 4.0;
   string per[4] = {"Today","This Week","This Month","Total"};
   for(int i = 0; i < 4; i++)
     {
      double pfin = PeriodPF(m_pa_period[i]);
      double wr = (m_pa_period[i].trades > 0)
                  ? (100.0 * m_pa_period[i].wins / m_pa_period[i].trades) : 0.0;
      int n_tr = m_pa_period[i].trades;
      int n_wi = m_pa_period[i].wins;
      int n_lo = m_pa_period[i].losses;
      double n_net = m_pa_period[i].net;
      int y = ry + (int)(i * rh) + (int)(4 * s);
      PU_TxtFit("pfP" + IntegerToString(i),per[i],r[0] + (int)(18 * s),y,PU_TXT_HI,fs,
                (int)(72 * s),false,PU_FONT,ANCHOR_LEFT_UPPER);
      PU_TxtFit("pfT" + IntegerToString(i),IntegerToString(n_tr),r[0] + (int)(152 * s),y,
                PU_TXT_HI,fs,(int)(58 * s),false,PU_MONO,ANCHOR_RIGHT_UPPER);
      PU_TxtFit("pfW" + IntegerToString(i),IntegerToString(n_wi),r[0] + (int)(216 * s),y,
                PU_TXT_HI,fs,(int)(54 * s),false,PU_MONO,ANCHOR_RIGHT_UPPER);
      PU_TxtFit("pfL" + IntegerToString(i),IntegerToString(n_lo),r[0] + (int)(288 * s),y,
                PU_TXT_HI,fs,(int)(62 * s),false,PU_MONO,ANCHOR_RIGHT_UPPER);
      //--- same zero-state rule as the KPI cards: no history -> placeholder,
      //--- never a green "+$0.00" that looks like a real result
      bool row_has = (n_tr > 0);
      PU_TxtFit("pfN" + IntegerToString(i),
                row_has ? ((n_net >= 0.0 ? "+" : "") + PUMoney(n_net)) : "--",
                r[0] + (int)(386 * s),y,
                row_has ? ((n_net >= 0.0) ? PU_GREEN : PU_RED) : PU_TXT_DIM,fs,
                (int)(92 * s),true,PU_MONO,ANCHOR_RIGHT_UPPER);
      PU_TxtFit("pfR" + IntegerToString(i),
                row_has ? StringFormat("%.1f%%",wr) : "--",
                r[0] + PW - (int)(18 * s),y,
                row_has ? PU_GREEN : PU_TXT_DIM,fs,(int)(48 * s),true,PU_MONO,
                ANCHOR_RIGHT_UPPER);
     }
  }

//+------------------------------------------------------------------+
//| Telemetry layout - the ONE place cell widths/origins are decided. |
//|                                                                  |
//| The icons are painted in the static bitmap phase and the values in |
//| the text phase. They used to compute their x positions separately: |
//| the bitmap from a hardcoded adv[5] table, the text from measured   |
//| widths. At s=1 they disagreed by up to 107 px, so every value sat  |
//| under the NEXT column's icon - exactly what the clock/date/         |
//| session/countdown misalignment was.                                |
//+------------------------------------------------------------------+
void PU_LayoutTelemetry(double s)
  {
   int lfs = (int)MathRound(22.0 * s);
   int cfs = (int)MathRound(12.5 * s);
   g_tele_vfs = lfs;
   g_tele_cfs = cfs;
   int mw0 = PU_TextW("00:00:00",lfs,PU_MONO);
   int mw1 = PU_TextW(PU_PD(),lfs,PU_MONO);
   int mw2 = PU_TextW("MN1",lfs,PU_MONO);
   int mw3 = PU_TextW("New York",lfs,PU_MONO);
   int mw4 = PU_TextW("00:00:00",lfs,PU_MONO);
   g_tele_cellw[0] = MathMax(mw0,cfs * 6) + (int)(26 * s);
   g_tele_cellw[1] = MathMax(mw1,cfs * 4) + (int)(26 * s);
   g_tele_cellw[2] = MathMax(mw2,cfs * 2) + (int)(26 * s);
   g_tele_cellw[3] = MathMax(mw3,cfs * 7) + (int)(26 * s);
   g_tele_cellw[4] = MathMax(mw4,cfs * 9) + (int)(26 * s);

   //--- g_tele_x is ABSOLUTE (chart) coordinates. The text phase draws in
   //--- absolute space; the bitmap phase subtracts the panel origin itself.
   int x0     = L_tele[0] + (int)(12 * s);
   int avail  = L_tele[2] - (int)(12 * s) - (int)(12 * s);
   int need   = g_tele_cellw[0] + g_tele_cellw[1] + g_tele_cellw[2] +
                g_tele_cellw[3] + g_tele_cellw[4];
   if(need > avail && need > 0)
     {
      double k = (double)avail / (double)need;
      for(int i = 0; i < 5; i++) g_tele_cellw[i] = (int)(g_tele_cellw[i] * k);
     }
   int x = x0;
   for(int j = 0; j < 5; j++)
     {
      g_tele_x[j] = x;
      x += g_tele_cellw[j];
     }
  }

void PU_DrawTelemetryValues(double s)
  {
   int r[4]; ArrayCopy(r,L_tele);
   int lx  = r[0] + (int)(12 * s);

   string lbl[5] = {"Clock","Date","TF","Session","Countdown"};
   string val[5];
   val[0] = TimeToString(TimeCurrent(),TIME_SECONDS);
   val[1] = PU_PD();
   val[2] = X9PeriodLabel();
   val[3] = PU_Session();
   val[4] = g_pu_cd_text;

   //--- cell widths are DERIVED from the strings that actually have to fit,
   //--- so no value can ever spill into its neighbour. Each cell keeps a
   //--- fixed gutter, and the generic "adv" table that caused the overlap is
   //--- gone: two different values in the same slot used to overrun.
   PU_LayoutTelemetry(s);
   int cfs = g_tele_vfs;          // MUST be the size the layout measured with
   int lfs = g_tele_cfs;
   for(int i = 0; i < 5; i++)
     {
      int cellw = g_tele_cellw[i];
      int x     = g_tele_x[i];
      int iw = (int)(17 * s);
      //--- the caption starts after the icon; the value starts at the cell
      //--- origin. Both are CLIPPED to their cell, never to the panel, so a
      //--- long caption ("Countdown") can no longer run into the value of the
      //--- next column.
      int capw = cellw - iw - (int)(13 * s);
      if(capw < (int)(20 * s)) capw = (int)(20 * s);
      PU_TxtFitFloor("telL" + IntegerToString(i),lbl[i],
                     x + iw + (int)(7 * s),r[1] + (int)(16 * s),
                     C'208,214,224',lfs,capw,(int)MathRound(9 * s),false,PU_FONT,
                     ANCHOR_LEFT_UPPER);
      color vc = (i == 2) ? PU_GOLD_L : PU_TXT_HI;
      //--- values are right-pinned inside their cell with a real gutter. Left
      //--- anchored values used to grow straight through the next caption.
      int vmax = cellw - (int)(16 * s);
      if(vmax < (int)(24 * s)) vmax = (int)(24 * s);
      int vfs = (i == 2) ? (int)MathRound(20 * s) : cfs;
      PU_TxtFitFloor("telV" + IntegerToString(i),val[i],
                     x + cellw - (int)(8 * s),r[1] + (int)(40 * s),vc,
                     vfs,vmax,(int)MathRound(10 * s),true,PU_MONO,
                     ANCHOR_RIGHT_UPPER);
     }
  }


void PU_DrawEquityCharts(double s)
  {
   // axis labels + period labels are static per layout; the live curve is
   // rasterized by PU_EquityCurve() into its own bitmap.
   int r[4]; ArrayCopy(r,L_paeq);
   int hdr = (int)MathRound(38 * s);
   int bx = (int)(14 * s);
   int by = hdr + (int)(10 * s);
   int bw = r[2] - (int)(28 * s) - (int)(46 * s);
   int bh = r[3] - hdr - (int)(10 * s) - (int)(74 * s);

   double vmin, vmax;
   PU_EqRange(vmin,vmax);
   int fs = (int)MathRound(13 * s);
   for(int i = 0; i < 5; i++)
     {
      double v = vmax - (vmax - vmin) * i / 4.0;
      PU_TxtFit("eqY" + IntegerToString(i),PUCompact(v),r[0] + bx + bw + (int)(9 * s),
                r[1] + by + bh * i / 4 - (int)(8 * s),PU_TXT,fs,(int)(42 * s),false,PU_MONO,
                ANCHOR_LEFT_UPPER);
     }
   // x labels: taken from the points actually plotted, not from a clock
   // window. With no closed trades the window was 0, so all four labels
   // collapsed onto TimeCurrent() and printed the same stamp four times.
   int npts = m_eq_count;
   datetime t_first = 0, t_last = 0;
   if(npts > 0)
     {
      t_first = m_eq_points[0].time;
      t_last  = m_eq_points[npts - 1].time;
     }
   bool have_span = (t_first > 0 && t_last > t_first);
   for(int k = 0; k < 4; k++)
     {
      datetime t;
      if(have_span) t = t_first + (datetime)((double)(t_last - t_first) * (double)k / 3.0);
      else          t = (t_last > 0) ? t_last : TimeCurrent();
      //--- a zero-length series cannot produce four distinct labels
      if(!have_span && k > 0)
        {
         ObjectDelete(0,PU_PFX + "t_eqX" + IntegerToString(k));
         continue;
        }
      ENUM_ANCHOR_POINT an = (k == 0) ? ANCHOR_LEFT_UPPER : ((k == 3) ? ANCHOR_RIGHT_UPPER : ANCHOR_UPPER);
      int xx = r[0] + bx + bw * k / 3;
      string stamp = have_span ? TimeToString(t,TIME_DATE | TIME_MINUTES)
                               : TimeToString(t,TIME_MINUTES);
      PU_TxtFit("eqX" + IntegerToString(k),stamp,xx,
                r[1] + by + bh + (int)(9 * s),PU_TXT_MUT,(int)MathRound(12 * s),
                (int)(bw / 3 - 6 * s),false,PU_FONT,an);
     }
   // legend: right-aligned against the expand button, never under it
   int legend_r = L_eq_expand[0] - (int)(8 * s);
   int lx = legend_r - (int)(124 * s);
   I_DotLegend(lx,r[1] + (int)(20 * s),C'56,168,235');
   PU_Txt("eqLeg1","Equity",lx + (int)(10 * s),r[1] + (int)(12 * s),PU_TXT,(int)MathRound(12.5 * s),false,PU_FONT);
   lx += (int)(70 * s);
   I_DotLegend(lx,r[1] + (int)(20 * s),PU_GOLD_L);
   PU_Txt("eqLeg2","HWM",lx + (int)(10 * s),r[1] + (int)(12 * s),PU_TXT,(int)MathRound(12.5 * s),false,PU_FONT);
  }

void I_DotLegend(int cx,int cy,color col)
  {
   for(int yy = -3; yy <= 3; yy++)
      for(int xx = -3; xx <= 3; xx++)
         if(xx * xx + yy * yy <= 9) PU_Blend(cx + xx,cy + yy,col,255);
  }

int PU_WindowSeconds()
  {
   switch(g_pu_eq_btn)
     {
      case 1: return(86400);
      case 2: return(1209600);
      default: return(0);
     }
  }

void PU_EqRange(double &vmin,double &vmax)
  {
   int win = PU_WindowSeconds();
   datetime cut = (win > 0) ? (datetime)(TimeCurrent() - win) : 0;
   bool any = false;
   vmin = 0.0; vmax = 0.0;
   for(int i = 0; i < m_eq_count; i++)
     {
      if(cut > 0 && m_eq_points[i].time < cut) continue;
      double v = m_eq_points[i].equity;
      if(!any) { vmin = v; vmax = v; any = true; }
      else
        {
         if(v < vmin) vmin = v;
         if(v > vmax) vmax = v;
        }
     }
   if(!any)
     {
      vmin = AccountBalance() * 0.98;
      vmax = AccountBalance() * 1.02;
     }
   double pad = (vmax - vmin) * 0.10;
   if(pad < 0.01) pad = MathMax(1.0,MathAbs(vmax) * 0.01);
   vmin -= pad;
   vmax += pad;
   // round the axis to pleasant steps
   double lg = MathLog((vmax - vmin) / 4.0) / MathLog(10.0);
   double step = MathPow(10.0,MathFloor(lg));
   if(step <= 0.0) step = 1.0;
   vmin = MathFloor(vmin / step) * step;
   vmax = MathCeil(vmax / step) * step;
  }

//==================================================================
// 13. LIVE EQUITY CURVE RASTER (cyan equity + gold dashed HWM + fill)
//==================================================================
void PU_EqPx(int x,int y,uint v)
  {
   if(x < 0 || y < 0 || x >= g_pu_eq_w || y >= g_pu_eq_h) return;
   g_pu_eq_buf[y * g_pu_eq_w + x] = v;
  }

void PU_EqBlend(int x,int y,int r,int g,int b,int a)
  {
   if(x < 0 || y < 0 || x >= g_pu_eq_w || y >= g_pu_eq_h) return;
   if(a <= 0) return;
   if(a > 255) a = 255;
   int i = y * g_pu_eq_w + x;
   uint d = g_pu_eq_buf[i];
   int dr = (int)((d >> 16) & 0xFF), dg = (int)((d >> 8) & 0xFF), db = (int)(d & 0xFF);
   int nr = (r * a + dr * (255 - a)) / 255;
   int ng = (g * a + dg * (255 - a)) / 255;
   int nb = (b * a + db * (255 - a)) / 255;
   g_pu_eq_buf[i] = PU_Argb(255,(uchar)nr,(uchar)ng,(uchar)nb);
  }

//==================================================================
// 13c. CLICK HOTSPOTS
//
//  Why this exists: the dashboard is painted as a few large bitmaps, so
//  there is no per-button object for the terminal to click. Two things
//  were tried before and both failed:
//
//   1. SELECTABLE=false on the bitmaps -> the terminal swallowed the click
//      and delivered NOTHING. Every button was dead.
//   2. SELECTABLE=true  on the bitmaps -> clicks arrived, but the panel
//      became DRAGGABLE (icons visibly slid away on click) and the chart
//      lost wheel-zoom / drag-scroll, because the terminal routed those
//      gestures to the selected object.
//
//  The correct answer is a layer of real OBJ_BUTTONs: they receive
//  OBJECT_CLICK natively, they are not movable, and they do not take the
//  wheel away from the chart. Each one is dressed to be invisible (no
//  border, no colour, no text) so it only acts as a hit target.
//==================================================================
#define PU_HOT_PFX "GX9H_"

void PU_HotCreate(string key,int x,int y,int w,int h)
  {
   if(w < 2 || h < 2) return;
   string nm = PU_HOT_PFX + key;
   if(ObjectFind(0,nm) < 0)
     {
      ObjectCreate(0,nm,OBJ_BUTTON,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,nm,OBJPROP_BACK,false);
      ObjectSetInteger(0,nm,OBJPROP_BORDER_COLOR,clrNONE);
      ObjectSetInteger(0,nm,OBJPROP_BGCOLOR,clrNONE);
      ObjectSetInteger(0,nm,OBJPROP_COLOR,clrNONE);
      ObjectSetString(0,nm,OBJPROP_TEXT,"");
      ObjectSetString(0,nm,OBJPROP_FONT,PU_FONT);
      ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,1);
     }
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,nm,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,nm,OBJPROP_YSIZE,h);
   //--- above the bitmaps (which sit at zorder 10) so it gets the click,
   //--- but drawn invisible so it never shows
   ObjectSetInteger(0,nm,OBJPROP_ZORDER,200);
  }

//+------------------------------------------------------------------+
//| Rebuild every hotspot from the current layout.                    |
//| Cheap (a few dozen ObjectSetInteger calls) and idempotent, so it  |
//| can run on every layout change without leaking objects.           |
//+------------------------------------------------------------------+
void PU_SyncHotspots()
  {
   int x, y, w, h;

   //--- dock: 9 buttons
   for(int d = 0; d < PU_DOCK_N; d++)
      PU_HotCreate("dock" + IntegerToString(d),
                   L_dock_btn[d][0],L_dock_btn[d][1],
                   L_dock_btn[d][2],L_dock_btn[d][3]);

   //--- timeframe chips
   for(int t = 0; t < PU_TF_N; t++)
      PU_HotCreate("tf" + IntegerToString(t),
                   L_tf_chip[t][0],L_tf_chip[t][1],
                   L_tf_chip[t][2],L_tf_chip[t][3]);

   //--- command-bar tools
   for(int i = 0; i < PU_TOOL_N; i++)
      PU_HotCreate("tool" + IntegerToString(i),
                   L_tool[i][0],L_tool[i][1],L_tool[i][2],L_tool[i][3]);

   //--- profit-analyser period chips
   for(int c = 0; c < PU_PA_CHIPS; c++)
      PU_HotCreate("pachip" + IntegerToString(c),
                   L_pa_chip[c][0],L_pa_chip[c][1],
                   L_pa_chip[c][2],L_pa_chip[c][3]);

   //--- equity period buttons
   for(int e = 0; e < PU_EQ_BTNS; e++)
      PU_HotCreate("eqbtn" + IntegerToString(e),
                   L_eq_btn[e][0],L_eq_btn[e][1],
                   L_eq_btn[e][2],L_eq_btn[e][3]);

   //--- chart header chrome
   PU_HotCreate("replay",L_replay[0],L_replay[1],L_replay[2],L_replay[3]);
   PU_HotCreate("gear",  L_gear[0],  L_gear[1],  L_gear[2],  L_gear[3]);
   PU_HotCreate("eqexpand",L_eq_expand[0],L_eq_expand[1],
                L_eq_expand[2],L_eq_expand[3]);

   //--- panel close affordances
   PU_HotCreate("closeTrades",L_close_trades[0],L_close_trades[1],
                L_close_trades[2],L_close_trades[3]);
   PU_HotCreate("closeRisk",L_close_risk[0],L_close_risk[1],
                L_close_risk[2],L_close_risk[3]);
  }

void PU_CleanHotspots()
  {
   ObjectsDeleteAll(0,PU_HOT_PFX);
  }

//==================================================================
// 13b. VIRTUAL CHART - the price panel is a real raster here, not a
//      window onto the terminal's own chart.
//
//  Why: the bezel used to have a transparent hole punched in it so the
//  native candles showed through. That works, but it means the "chart"
//  is whatever the terminal happens to be showing - any pan, scroll or
//  zoom leaks straight into the dashboard, and the panel cannot be
//  themed. This module rasterises the bars into its own ARGB buffer and
//  publishes it as a bitmap label, so the panel is self-contained: it
//  paints its own background, grid, candles and overlays.
//==================================================================
void PU_VcPx(int x,int y,uint v)
  {
   if(x < 0 || y < 0 || x >= g_pu_vc_w || y >= g_pu_vc_h) return;
   g_pu_vc_buf[y * g_pu_vc_w + x] = v;
  }

void PU_VcBlend(int x,int y,int r,int g,int b,int a)
  {
   if(x < 0 || y < 0 || x >= g_pu_vc_w || y >= g_pu_vc_h) return;
   if(a <= 0) return;
   if(a > 255) a = 255;
   int i = y * g_pu_vc_w + x;
   uint d = g_pu_vc_buf[i];
   int dr = (int)((d >> 16) & 0xFF), dg = (int)((d >> 8) & 0xFF), db = (int)(d & 0xFF);
   int nr = (r * a + dr * (255 - a)) / 255;
   int ng = (g * a + dg * (255 - a)) / 255;
   int nb = (b * a + db * (255 - a)) / 255;
   g_pu_vc_buf[i] = PU_Argb(255,(uchar)nr,(uchar)ng,(uchar)nb);
  }

void PU_VcFill(int x0,int y0,int x1,int y1,uint v)
  {
   if(x0 < 0) x0 = 0;
   if(y0 < 0) y0 = 0;
   if(x1 > g_pu_vc_w - 1) x1 = g_pu_vc_w - 1;
   if(y1 > g_pu_vc_h - 1) y1 = g_pu_vc_h - 1;
   for(int y = y0; y <= y1; y++)
     {
      int row = y * g_pu_vc_w;
      for(int x = x0; x <= x1; x++)
         g_pu_vc_buf[row + x] = v;
     }
  }

void PU_VcVLine(int x,int y0,int y1,uint v)
  {
   if(x < 0 || x >= g_pu_vc_w) return;
   if(y0 > y1) { int t = y0; y0 = y1; y1 = t; }
   if(y0 < 0) y0 = 0;
   if(y1 > g_pu_vc_h - 1) y1 = g_pu_vc_h - 1;
   for(int y = y0; y <= y1; y++) g_pu_vc_buf[y * g_pu_vc_w + x] = v;
  }

void PU_VcHLine(int x0,int x1,int y,uint v)
  {
   if(y < 0 || y >= g_pu_vc_h) return;
   if(x0 > x1) { int t = x0; x0 = x1; x1 = t; }
   if(x0 < 0) x0 = 0;
   if(x1 > g_pu_vc_w - 1) x1 = g_pu_vc_w - 1;
   int row = y * g_pu_vc_w;
   for(int x = x0; x <= x1; x++) g_pu_vc_buf[row + x] = v;
  }

//--- vertical fade so the plot sinks into the panel at the bottom edge
void PU_VcVignette()
  {
   int rows = g_pu_vc_h / 3;
   for(int y = g_pu_vc_h - rows; y < g_pu_vc_h; y++)
     {
      int d = y - (g_pu_vc_h - rows);
      int a = (int)(70.0 * (double)d / (double)(rows > 0 ? rows : 1));
      int row = y * g_pu_vc_w;
      for(int x = 0; x < g_pu_vc_w; x++)
        {
         uint v = g_pu_vc_buf[row + x];
         int r = (int)((v >> 16) & 0xFF), g = (int)((v >> 8) & 0xFF), b = (int)(v & 0xFF);
         g_pu_vc_buf[row + x] = PU_Argb(255,(uchar)(r * (255 - a) / 255),
                                        (uchar)(g * (255 - a) / 255),
                                        (uchar)(b * (255 - a) / 255));
        }
     }
  }

//+------------------------------------------------------------------+
//| Rasterise the visible bars into g_pu_vc_buf                      |
//|                                                                  |
//| Bars are addressed the way the chart addresses them: index 0 is  |
//| the newest bar, and CHART_SHIFT (when the user scrolls back) and  |
//| CHART_FIRST_VISIBLE_BAR give the window. Because the whole panel  |
//| is a raster, the terminal's own chart can show anything at all.   |
//+------------------------------------------------------------------+
bool PU_VirtualChartBuild(double s)
  {
   int bw_px = L_plot[2];
   int bh_px = L_plot[3];
   if(bw_px < 24 || bh_px < 24) return(false);
   int avail = MathMin(Bars, ArraySize(Close));
   if(avail < 2) return(false);

   //--- cap the buffer: a full-chart-rect bitmap is fine but pointless
   if(bw_px != g_pu_vc_w || bh_px != g_pu_vc_h)
     {
      g_pu_vc_w = bw_px;
      g_pu_vc_h = bh_px;
      ArrayResize(g_pu_vc_buf,g_pu_vc_w * g_pu_vc_h);
     }
   int total = g_pu_vc_w * g_pu_vc_h;
   for(int i = 0; i < total; i++) g_pu_vc_buf[i] = PU_ArgbC(C'5,7,10',255);

   //--- which bars are on screen? --------------------------------
   //--- CHART_FIRST_VISIBLE_BAR is the index of the LEFTMOST visible bar
   //--- counted from the right edge (0 = newest). It already respects
   //--- CHART_SHIFT, so scrolling back moves it without extra handling.
   int first_vis = (int)ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR,0);
   int vis_bars  = (int)ChartGetInteger(0,CHART_VISIBLE_BARS,0);

   if(vis_bars < 2 || first_vis < 1 || first_vis >= avail)
     {
      //--- no usable chart geometry (detached window, tiny panel, or the
      //--- chart is still loading): fall back to the newest N bars so the
      //--- panel never renders empty
      vis_bars  = MathMin(avail,180);
      first_vis = vis_bars - 1;
     }
   //--- INDEXING TRAP: MQL4 numbers bars from the RIGHT (index 0 = newest)
   //--- while CHART_FIRST_VISIBLE_BAR is the LEFTMOST visible slot, i.e. the
   //--- OLDEST index on screen. Treating it as "newest" shifted the whole
   //--- window into the past by vis_bars, so the panel drew old history and
   //--- looked like it was not tracking live data (and the time axis read
   //--- right-to-left).
   int k_left  = MathMin(first_vis,avail - 1);          // LARGEST index, drawn at x=0
   int k_right = MathMax(0,k_left - (vis_bars - 1));    // SMALLEST index, drawn at the right
   int k_old   = k_left;                                // oldest bar (largest index)
   int k_new   = k_right;                               // newest bar (index 0..)
   int nb = k_left - k_right + 1;
   if(nb < 2) return(false);

   //--- price window over exactly the visible bars ---------------
   double hi = High[k_old], lo = Low[k_old];
   for(int k = k_right; k <= k_left; k++)
     {
      if(High[k] > hi) hi = High[k];
      if(Low[k]  < lo) lo = Low[k];
     }
   if(hi <= lo) { hi = lo + Point * 10.0; }
   double pad = (hi - lo) * 0.045;              // headroom for the level tags
   hi += pad;
   lo -= pad;
   double rng = hi - lo;
   if(rng <= 0.0) rng = 1.0;
   g_pu_vc_hi = hi;
   g_pu_vc_lo = lo;
   g_pu_vc_first = k_old;      // largest index on screen (leftmost column)
   g_pu_vc_drawn = nb;

   //--- horizontal grid: 5 lines, dotted, one every 1/4 ----------
   for(int gi = 1; gi < 5; gi++)
     {
      int gy = (int)((double)bh_px * (double)gi / 5.0);
      for(int gx = 0; gx < bw_px; gx += 3)
         PU_VcBlend(gx,gy,40,47,58,190);
     }
   //--- vertical grid: 4 columns
   for(int gj = 1; gj < 4; gj++)
     {
      int gx2 = (int)((double)bw_px * (double)gj / 4.0);
      for(int gy2 = 0; gy2 < bh_px; gy2 += 3)
         PU_VcBlend(gx2,gy2,34,40,50,170);
     }

   //--- bars -----------------------------------------------------
   //--- two rendering modes: one bar per column (crisp candles) or, when
   //--- zoomed out past one bar per pixel, a hi/lo envelope per column.
   double bars_per_px = (double)nb / (double)bw_px;
   g_pu_vc_bat = (int)(bars_per_px + 0.5);
   bool envelope = (bars_per_px > 2.2);
   uint up_body = PU_ArgbC(C'34,226,122',255), dn_body = PU_ArgbC(C'255,74,92',255);
   uint up_wick = PU_ArgbC(C'96,240,168',255), dn_wick = PU_ArgbC(C'255,132,144',255);

   if(!envelope)
     {
      int spacing = (int)MathFloor((double)bw_px / (double)nb);
      if(spacing < 1) spacing = 1;
      int bodyw = spacing - 1;
      if(bodyw < 1) bodyw = 1;
      if(bodyw > 9) bodyw = 9;
      for(int bi = 0; bi < nb; bi++)
        {
         //--- x=0 is the OLDEST bar, so walk the index DOWNWARD as x grows
         int k = k_left - bi;
         if(k < 0) k = 0;
         int x = (int)((double)bi * (double)bw_px / (double)nb);
         double o = Open[k], c = Close[k], hh = High[k], ll = Low[k];
         bool up = (c >= o);
         int yh = (int)((hi - hh) / rng * (double)(bh_px - 1));
         int yl = (int)((hi - ll) / rng * (double)(bh_px - 1));
         int yo = (int)((hi - o)  / rng * (double)(bh_px - 1));
         int yc = (int)((hi - c)  / rng * (double)(bh_px - 1));
         if(yh < 0) yh = 0;
         if(yl > bh_px - 1) yl = bh_px - 1;
         //--- wick
         int wx = x + bodyw / 2;
         PU_VcVLine(wx,yh,yl,up ? up_wick : dn_wick);
         //--- body
         int ytop = MathMin(yo,yc), ybot = MathMax(yo,yc);
         if(ybot - ytop < 1) ybot = ytop + 1;
         uint col = up ? up_body : dn_body;
         for(int bx = x; bx < x + bodyw && bx < bw_px; bx++)
           {
            PU_VcVLine(bx,ytop,ybot,col);
            //--- a single lighter pixel along the top edge gives the body
            //--- a lit rim without a second full pass
            if(up) PU_VcPx(bx,ytop,PU_ArgbC(C'150,255,198',255));
           }
        }
     }
   else
     {
      //--- hi/lo envelope: one column per pixel bucket
      int per = (int)MathCeil(bars_per_px);
      if(per < 1) per = 1;
      for(int x3 = 0; x3 < bw_px; x3++)
        {
         //--- bucket the visible index range from the left (oldest) edge
         int start = k_left - (int)((double)x3 * bars_per_px);
         int end   = k_left - (int)((double)(x3 + 1) * bars_per_px) + 1;
         if(end > start) end = start;
         if(end < k_right) end = k_right;
         if(start < k_right) break;
         if(start > k_left) start = k_left;
         double bhi = High[start], blo = Low[start];
         double bop = Open[start];
         for(int q = start; q <= end; q++)
           {
            if(High[q] > bhi) bhi = High[q];
            if(Low[q]  < blo) blo = Low[q];
           }
         double bcls = Close[end];
         bool up2 = (bcls >= bop);
         int yh3 = (int)((hi - bhi) / rng * (double)(bh_px - 1));
         int yl3 = (int)((hi - blo) / rng * (double)(bh_px - 1));
         if(yh3 < 0) yh3 = 0;
         if(yl3 > bh_px - 1) yl3 = bh_px - 1;
         if(yl3 <= yh3) yl3 = yh3 + 1;
         PU_VcBlend(x3,yh3,(up2 ? 96 : 255),(up2 ? 240 : 132),(up2 ? 168 : 144),210);
         PU_VcBlend(x3,yl3,(up2 ? 96 : 255),(up2 ? 240 : 132),(up2 ? 168 : 144),210);
         for(int fy2 = yh3; fy2 <= yl3; fy2++)
            PU_VcBlend(x3,fy2,(up2 ? 34 : 255),(up2 ? 226 : 74),(up2 ? 122 : 92),120);
        }
     }

   PU_VcVignette();
   return(true);
  }

//+------------------------------------------------------------------+
//| Publish the raster as the plot bitmap                            |
//+------------------------------------------------------------------+
void PU_VirtualChartPublish()
  {
   if(g_pu_vc_w < 8 || g_pu_vc_h < 8) return;
   string res = "::GX9P_VC_" + IntegerToString(ChartID());
   if(!ResourceCreate(res,g_pu_vc_buf,(uint)g_pu_vc_w,(uint)g_pu_vc_h,0,0,
                      (uint)g_pu_vc_w,COLOR_FORMAT_ARGB_NORMALIZE))
      return;
   PU_RegRes(res);
   string nm = PU_PFX + "vchart";
   if(ObjectFind(0,nm) < 0)
     {
      ObjectCreate(0,nm,OBJ_BITMAP_LABEL,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_BACK,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);  // not draggable
      ObjectSetInteger(0,nm,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
     }
   ObjectSetString(0,nm,OBJPROP_BMPFILE,0,res);
   ObjectSetString(0,nm,OBJPROP_BMPFILE,1,res);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,L_plot[0]);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,L_plot[1]);
   ObjectSetInteger(0,nm,OBJPROP_XSIZE,g_pu_vc_w);
   ObjectSetInteger(0,nm,OBJPROP_YSIZE,g_pu_vc_h);
  }

//+------------------------------------------------------------------+
//| Refresh the virtual chart (cheap guard - rebuild only on change) |
//+------------------------------------------------------------------+
void PU_VirtualChart(double s)
  {
   int bw_px = L_plot[2], bh_px = L_plot[3];
   if(bw_px < 24 || bh_px < 24) return;
   //--- Cache key. Time[0] is the OPEN time of the forming bar and only
   //--- changes when a NEW bar appears - on M15 that is every 15 minutes. The
   //--- forming candle's Close/High/Low move on every tick, so keying on
   //--- Time[0] alone froze the plot for the whole bar ("the simulated chart
   //--- doesn't show real data in live"). Include the live OHLC of bar 0 and
   //--- throttle to ~4 rebuilds per second.
   static datetime last_t = 0;
   static double   last_c = 0.0, last_h = 0.0, last_l = 0.0;
   static int last_first = -1, last_vis = -1, last_w = -1, last_hh = -1;
   static uint last_ms = 0;
   datetime newest_t = (Bars > 0) ? Time[0] : 0;
   double   c0 = (Bars > 0) ? Close[0] : 0.0;
   double   h0 = (Bars > 0) ? High[0]  : 0.0;
   double   l0 = (Bars > 0) ? Low[0]   : 0.0;
   int first_vis = (int)ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR,0);
   int vis_bars  = (int)ChartGetInteger(0,CHART_VISIBLE_BARS,0);
   uint now_ms   = GetTickCount();
   bool unchanged = (newest_t == last_t && c0 == last_c && h0 == last_h &&
                     l0 == last_l && first_vis == last_first &&
                     vis_bars == last_vis && bw_px == last_w &&
                     bh_px == last_hh && ObjectFind(0,PU_PFX + "vchart") >= 0);
   if(unchanged && (now_ms - last_ms) < 250) return;
   last_t = newest_t; last_c = c0; last_h = h0; last_l = l0;
   last_first = first_vis; last_vis = vis_bars;
   last_w = bw_px; last_hh = bh_px; last_ms = now_ms;

   if(!PU_VirtualChartBuild(s)) return;
   PU_VirtualChartPublish();
  }

void PU_EquityCurve(double s)
  {
   //--- the raster is expensive: rebuild at most twice a second, or when
   //--- the data / window / geometry actually changed.
   static datetime last_draw = 0;
   static int      last_n    = -1;
   static int      last_btn  = -1;
   static int      last_w    = -1;
   static int      last_h    = -1;
   int want_w = L_paeq[2], want_h = L_paeq[3];
   if(TimeLocal() == last_draw && m_eq_count == last_n && g_pu_eq_btn == last_btn &&
      want_w == last_w && want_h == last_h && ObjectFind(0,PU_PFX + "eqcurve") >= 0)
      return;
   last_draw = TimeLocal();
   last_n = m_eq_count;
   last_btn = g_pu_eq_btn;
   last_w = want_w;
   last_h = want_h;

   int r[4]; ArrayCopy(r,L_paeq);
   int hdr = (int)MathRound(38 * s);
   int bx = (int)(14 * s);
   int by = hdr + (int)(10 * s);
   int bw = r[2] - (int)(28 * s) - (int)(46 * s);
   int bh = r[3] - hdr - (int)(10 * s) - (int)(74 * s);
   if(bw < 40 || bh < 30) return;

   g_pu_eq_w = bw - 4;
   g_pu_eq_h = bh - 4;
   if(ArraySize(g_pu_eq_buf) < g_pu_eq_w * g_pu_eq_h)
      ArrayResize(g_pu_eq_buf,g_pu_eq_w * g_pu_eq_h);
   int total = g_pu_eq_w * g_pu_eq_h;
   for(int i = 0; i < total; i++) g_pu_eq_buf[i] = PU_ArgbC(C'9,13,20',255);

   //--- collect the visible slice
   double vmin, vmax;
   PU_EqRange(vmin,vmax);
   double span = vmax - vmin;
   if(span < 0.0000001) span = 1.0;
   int win = PU_WindowSeconds();
   datetime cut = (win > 0) ? (datetime)(TimeCurrent() - win) : 0;

   double vals[1024];
   double hwms[1024];
   ArrayInitialize(vals,0.0);
   ArrayInitialize(hwms,0.0);
   int n = 0;
   double runmax = 0.0;
   for(int p = 0; p < m_eq_count && n < 1024; p++)
     {
      if(cut > 0 && m_eq_points[p].time < cut) continue;
      vals[n] = m_eq_points[p].equity;
      if(m_eq_points[p].hwm > runmax) runmax = m_eq_points[p].hwm;
      hwms[n] = runmax;
      n++;
     }
   if(n < 2)
     {
      n = 0;
      runmax = 0.0;
      int start = MathMax(0,m_eq_count - 512);
      for(int q = start; q < m_eq_count && n < 1024; q++)
        {
         vals[n] = m_eq_points[q].equity;
         if(m_eq_points[q].hwm > runmax) runmax = m_eq_points[q].hwm;
         hwms[n] = runmax;
         n++;
        }
     }

   if(n >= 2)
     {
      int base = g_pu_eq_h;
      //--- SMOOTH: resample the series to the pixel width first, then run a
      //--- small gaussian pass. The raw closed-trade curve steps once per
      //--- trade, so with many trades packed into few pixels it read as a
      //--- jagged comb instead of the clean ramp in the reference design.
      int sw = g_pu_eq_w;
      if(sw > 2048) sw = 2048;
      //--- filled in full below, but initialise explicitly: MetaEditor warns
      //--- "possible use of uninitialized variable" and an uninitialised read
      //--- is a runtime fault risk, not a cosmetic warning.
      int smooth[2048];
      ArrayInitialize(smooth,0);
      for(int sx2 = 0; sx2 < sw; sx2++)
        {
         double fv = (sw > 1)
                     ? ((double)sx2 / (double)(sw - 1) * (double)(n - 1))
                     : 0.0;
         int i0 = (int)MathFloor(fv);
         int i1 = i0 + 1;
         if(i0 > n - 1) i0 = n - 1;
         if(i1 > n - 1) i1 = n - 1;
         if(i0 < 0) i0 = 0;
         if(i1 < 0) i1 = 0;
         double fr = fv - (double)i0;
         double vv = vals[i0] * (1.0 - fr) + vals[i1] * fr;
         smooth[sx2] = (int)(base - (vv - vmin) / span * base);
        }
      //--- gaussian-ish box blur, radius 4, two passes (~-50% mean step
      //--- roughness measured on a 91-trade series). Radius 1 was far too
      //--- weak: the 1 px comb survived and the curve still read as jagged.
      int kr = 4;
      for(int pass = 0; pass < 2; pass++)
        {
         int tmp3[2048];
         ArrayInitialize(tmp3,0);
         for(int q2 = 0; q2 < sw && q2 < 2048; q2++) tmp3[q2] = smooth[q2];
         for(int q3 = kr; q3 < sw - kr && q3 + kr < 2048; q3++)
           {
            int acc = 0;
            for(int kd = -kr; kd <= kr; kd++) acc += tmp3[q3 + kd];
            smooth[q3] = acc / (2 * kr + 1);
           }
        }

      // area fill (blue -> transparent)
      int prevy = (int)(base - (vals[0] - vmin) / span * base);
      for(int xx = 0; xx < g_pu_eq_w; xx++)
        {
         int idx = (int)((double)xx / (double)(g_pu_eq_w - 1) * (n - 1));
         if(idx < 0) idx = 0;
         if(idx > n - 1) idx = n - 1;
         int yy = (xx < sw) ? smooth[xx] : (int)(base - (vals[idx] - vmin) / span * base);
         if(yy < 0) yy = 0;
         if(yy > base) yy = base - 1;
         for(int fy = yy; fy < base; fy++)
           {
            double tt = (double)(fy - yy) / (double)((base - yy) > 0 ? (base - yy) : 1);
            int a = (int)(150.0 * MathPow(1.0 - tt,1.3) + 26.0);
            PU_EqBlend(xx,fy,26,104,190,a);
           }
         // cyan line
         int from = MathMin(prevy,yy), to = MathMax(prevy,yy);
         for(int ly = from; ly <= to; ly++) PU_EqPx(xx,ly,PU_Argb(255,58,190,240));
         PU_EqPx(xx,yy,PU_Argb(255,150,230,255));
         prevy = yy;
        }
      // gold dashed HWM staircase
      for(int xx2 = 0; xx2 < g_pu_eq_w; xx2++)
        {
         if((xx2 / 5) % 2 != 0) continue;
         int idx2 = (int)((double)xx2 / (double)(g_pu_eq_w - 1) * (n - 1));
         if(idx2 < 0) idx2 = 0;
         if(idx2 > n - 1) idx2 = n - 1;
         int yy2 = (int)(base - (hwms[idx2] - vmin) / span * base);
         if(yy2 < 0) yy2 = 0;
         if(yy2 > base - 1) yy2 = base - 1;
         PU_EqPx(xx2,yy2,PU_Argb(255,250,202,92));
         PU_EqBlend(xx2,yy2 + 1,178,132,36,120);
        }
     }

   //--- publish
   string res = "::GX9P_EQ_" + IntegerToString(ChartID());
   if(!ResourceCreate(res,g_pu_eq_buf,(uint)g_pu_eq_w,(uint)g_pu_eq_h,0,0,
                      (uint)g_pu_eq_w,COLOR_FORMAT_ARGB_NORMALIZE))
      return;
   PU_RegRes(res);
   string nm = PU_PFX + "eqcurve";
   if(ObjectFind(0,nm) < 0)
     {
      ObjectCreate(0,nm,OBJ_BITMAP_LABEL,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_BACK,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);  // not draggable
      ObjectSetInteger(0,nm,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
     }
   ObjectSetString(0,nm,OBJPROP_BMPFILE,0,res);
   ObjectSetString(0,nm,OBJPROP_BMPFILE,1,res);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,r[0] + bx + 2);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,r[1] + by + 2);
   ObjectSetInteger(0,nm,OBJPROP_XSIZE,g_pu_eq_w);
   ObjectSetInteger(0,nm,OBJPROP_YSIZE,g_pu_eq_h);
  }

//==================================================================
// 14. CHART LEVELS (Entry / SL / TP) - price labels, drawn by the EA
//==================================================================
void PU_DrawChartLevels()
  {
   double bid = (Bid > 0.0 ? Bid : Close[0]);
   double tp = 0.0, sl = 0.0, entry = 0.0;
   bool have = false;
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(!OrderSelect(i,SELECT_BY_POS,MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol()) continue;
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9) continue;
      int ty = OrderType();
      if(ty != OP_BUY && ty != OP_SELL) continue;
      entry = OrderOpenPrice(); sl = OrderStopLoss(); tp = OrderTakeProfit();
      have = true;
      break;
     }

   color colE = C'46,196,232';
   color colS = C'255,74,92';
   color colT = C'34,226,122';

   PU_LevelLine("lvlTP",tp,have && tp > 0.0,colT,"TP");
   PU_LevelLine("lvlEN",entry,have && entry > 0.0,colE,"Entry");
   PU_LevelLine("lvlSL",sl,have && sl > 0.0,colS,"SL");
  }

void PU_LevelLine(string key,double price,bool show,color col,string tag)
  {
   string ln = PU_PFX + key;
   string tx = PU_PFX + "t_" + key;
   if(!show)
     {
      ObjectDelete(0,ln);
      ObjectDelete(0,tx);
      return;
     }
   if(ObjectFind(0,ln) < 0)
     {
      ObjectCreate(0,ln,OBJ_HLINE,0,0,price);
      ObjectSetInteger(0,ln,OBJPROP_STYLE,STYLE_DASH);
      ObjectSetInteger(0,ln,OBJPROP_WIDTH,1);
      ObjectSetInteger(0,ln,OBJPROP_BACK,false);
      ObjectSetInteger(0,ln,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,ln,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,ln,OBJPROP_COLOR,col);
      //--- the level is drawn BEHIND the dashboard backdrop, so the opaque
      //--- desk hides it everywhere except inside the punched plot window
      ObjectSetInteger(0,ln,OBJPROP_ZORDER,-50);
      ObjectCreate(0,tx,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,tx,OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0,tx,OBJPROP_BACK,false);
      ObjectSetInteger(0,tx,OBJPROP_ZORDER,60);
      ObjectSetInteger(0,tx,OBJPROP_FONTSIZE,9);
      ObjectSetString(0,tx,OBJPROP_FONT,PU_MONO);
      ObjectSetInteger(0,tx,OBJPROP_COLOR,col);
      ObjectSetInteger(0,tx,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,tx,OBJPROP_HIDDEN,true);
     }
   ObjectSetDouble(0,ln,OBJPROP_PRICE,price);
   ObjectSetInteger(0,ln,OBJPROP_COLOR,col);
   ObjectSetDouble(0,tx,OBJPROP_PRICE,price);

   //--- the tag is a label inside the plot hole, positioned by the chart's
   //--- own time/price mapping so it always sits exactly on the line
   int sx = 0, sy = 0;
   bool ok = ChartTimePriceToXY(0,0,Time[0],price,sx,sy);
   if(ok && sy > L_plot[1] + 4 && sy < L_plot[1] + L_plot[3] - 16)
     {
      ObjectSetInteger(0,tx,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,tx,OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
      //--- right-align the tag inside the plot hole, level with the line
      int tag_w = (StringLen(tag) + StringLen(DoubleToString(price,Digits)) + 5) *
                  (int)MathRound(7 * g_pu_s);
      int tag_x = L_plot[0] + L_plot[2] - (int)(72 * g_pu_s) - tag_w;
      if(tag_x < L_plot[0] + 6) tag_x = L_plot[0] + 6;
      ObjectSetInteger(0,tx,OBJPROP_XDISTANCE,tag_x);
      ObjectSetInteger(0,tx,OBJPROP_YDISTANCE,sy - (int)(9 * g_pu_s));
      ObjectSetInteger(0,tx,OBJPROP_FONTSIZE,(int)MathMax(7,MathRound(9 * g_pu_s)));
     }
   else
      ObjectSetInteger(0,tx,OBJPROP_XDISTANCE,-10000);   // parked off-canvas

   ObjectSetString(0,tx,OBJPROP_TEXT,"  " + tag + "  " + DoubleToString(price,Digits) + "  ");
   ObjectSetInteger(0,tx,OBJPROP_COLOR,col);
  }

//==================================================================
// 15. PUBLIC ENTRY POINTS
//==================================================================
void PU_Clean()
  {
   PU_CleanHotspots();
   ObjectsDeleteAll(0,PU_PFX);
   //--- drop the raster resources too, otherwise every rebuild leaks a bitmap
   for(int i = 0; i < g_pu_res_n; i++) ResourceFree(g_pu_res_list[i]);
   g_pu_res_n = 0;
   g_pu_built = false;
  }

void PU_Init()
  {
   PU_Clean();
   g_pu_lay_w = -1;
   g_pu_lay_h = -1;
   g_pu_lay_s = -1;
   g_pu_built = false;
  }

void PU_BuildStatic()
  {
   int W = (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   int H = (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   if(W < 320) W = 320;
   if(H < 240) H = 240;

   double s;
   PanelGeometry(W,H,s);

   //--- geometry first, then the backdrop (it is punched along L_plot)
   if(W != g_pu_bg_w || H != g_pu_bg_h) PU_DrawPageBackdrop();
   PU_DrawBrand(s);
   PU_DrawAccount(s);
   PU_DrawTrades(s);
   PU_DrawStrat(s);
   PU_DrawTelemetry(s);
   PU_DrawChart(s);
   PU_DrawCmdBar(s);
   PU_DrawPAHead(s);
   PU_DrawPAKpi(s);
   PU_DrawPAPerf(s);
   PU_DrawPAEq(s);

   g_pu_lay_w = W;
   g_pu_lay_h = H;
   //--- the dock and the gauges own cached bitmaps that a rebuild invalidates
   g_pu_dock_state = -1;
   g_pu_risk_key   = "";
  }

//--- re-assert the stacking order. Setting OBJPROP_BMPFILE raises a bitmap
//--- above any label it overlaps, so a gauge or curve that repaints on its own
//--- schedule would otherwise bury the text under it. Called at the end of
//--- every render, this makes the order independent of draw sequence.
void PU_Restack()
  {
   int n = ObjectsTotal();
   for(int i = 0; i < n; i++)
     {
      string nm = ObjectName(0,i,-1,-1);
      if(StringFind(nm,PU_PFX) != 0) continue;
      int typ = ObjectType(nm);
      if(typ != OBJ_BITMAP_LABEL)
        {
         ObjectSetInteger(0,nm,OBJPROP_ZORDER,50);
         continue;
        }
      //--- bitmaps get three explicit layers so overlap is deterministic and
      //--- never depends on creation order:
      //---   5  page/desk backdrop
      //---   8  the virtual price plot (sits inside the chart bezel)
      //---  10  panels, cards, gauges, dock - everything that must cover it
      int z = 10;
      if(StringFind(nm,PU_PFX + "backdrop") == 0)      z = 5;
      else if(StringFind(nm,PU_PFX + "vchart") == 0)   z = 8;
      ObjectSetInteger(0,nm,OBJPROP_ZORDER,z);
     }
  }

void PU_Render()
  {
   int W = (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   int H = (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   if(W < 320 || H < 240) return;

   if(!g_pu_built)
     {
      PU_BuildStatic();
      g_pu_built = true;
     }
   else if(W != g_pu_lay_w || H != g_pu_lay_h)
     {
      // resize: throttled so a dragged window cannot stall the terminal
      static datetime last_build = 0;
      if(TimeLocal() - last_build >= 1)
        {
         last_build = TimeLocal();
         PU_BuildStatic();
        }
     }
   double s = g_pu_s;

   //--- PHASE 1: every bitmap must be (re)published BEFORE any label is
   //--- written. Re-publishing a bitmap with ObjectSetString(OBJPROP_BMPFILE)
   //--- raises it above the labels it overlaps, so gauges drawn after the
   //--- text pass used to bury their own numbers.
   PU_DrawDockStates(s);
   PU_DrawEquityCharts(s);
   PU_VirtualChart(s);        // rasterise + publish the price plot
   PU_EquityCurve(s);
   PU_DrawRiskGauges(s);

   //--- PHASE 2: chart-attached objects, then all text on top
   //--- ORDER MATTERS FOR RECOVERY: the text pass used to run unguarded. One
   //--- array-out-of-range inside it (the 'rvc' bug) aborted PU_Render()
   //--- before a single label was written, so the whole dashboard vanished
   //--- while the chart behind it kept working - almost impossible to
   //--- diagnose from a screenshot. The cheap, always-valid sections now paint
   //--- first so a fault in a later one cannot blank the entire panel.
   PU_DrawChartLevels();
   PU_DrawTradeRows(s);
   PU_DrawStrategyRows(s);
   PU_DrawKpiValues(s);
   PU_TextPass(s);
   PU_DrawPerfTable(s);
   PU_DrawTelemetryValues(s);
   PU_DrawPriceAxis(s);
   PU_Restack();
   ChartRedraw(0);
  }

//--- live risk gauges: repainted over the static wells ------------------
void PU_DrawRiskGauges(double s)
  {
   int r[4]; ArrayCopy(r,L_risk);
   int hdr = (int)MathRound(38 * s);
   int gy = hdr + (int)(58 * s);
   int gx1 = (int)(78 * s), gx2 = (int)(203 * s);
   int rad = (int)(46 * s);
   int thick = MathMax(5,(int)(8 * s));

   double eq = AccountEquity();
   double dd_d = (m_initial_daily_equity > 0.0)
                 ? MathMax(0.0,((m_initial_daily_equity - eq) / m_initial_daily_equity) * 100.0) : 0.0;
   double ref_peak = MathMax(m_peak_equity,MathMax(AccountBalance(),eq));
   double dd_t = (ref_peak > 0.0) ? MathMax(0.0,((ref_peak - eq) / ref_peak) * 100.0) : 0.0;

   //--- repaint only when a gauge value or its colour actually changed
   double u1k = dd_d / MathMax(0.01,InpMaxDailyDDPercent);
   double u2k = dd_t / MathMax(0.01,InpMaxTotalDDPercent);
   string key = StringFormat("%.4f|%.4f",u1k,u2k);
   if(key == g_pu_risk_key && ObjectFind(0,PU_PFX + "risk") >= 0) return;
   g_pu_risk_key = key;

   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(11 * s),2,hdr,0.98,PU_PANEL_T,C'38,31,18');
   I_Shield((int)(15 * s),(int)((hdr - 22 * s) / 2),(int)(22 * s));
   I_CloseX((int)(r[2] - 24 * s),(int)(14 * s),(int)(10 * s),C'168,142,108');
   PU_VLine((int)(140 * s),hdr + (int)(16 * s),r[3] - (int)(20 * s),C'52,46,34',140);
   PU_VLine((int)(252 * s),hdr + (int)(16 * s),r[3] - (int)(20 * s),C'52,46,34',140);

   double u1 = dd_d / MathMax(0.01,InpMaxDailyDDPercent);
   double p1 = MathMin(1.0,MathSqrt(MathMax(0.0,u1)));
   color c1 = (u1 >= 0.75) ? PU_RED : ((u1 >= 0.45) ? PU_AMBER : PU_GREEN);
   double u2 = dd_t / MathMax(0.01,InpMaxTotalDDPercent);
   double p2 = MathMin(1.0,MathSqrt(MathMax(0.0,u2)));
   color c2 = (u2 >= 0.75) ? PU_RED : ((u2 >= 0.45) ? PU_AMBER : PU_AMBER);

   I_Gauge(gx1,gy,rad,thick,p1,c1,22);
   I_Gauge(gx2,gy,rad,thick,p2,c2,22);
   PU_Publish(PU_PFX + "risk",r[0],r[1],r[2],r[3]);

   // redraw the title (it lives above the bitmap, so it survives)
   PU_GoldTxt("riskT","Risk Telemetry",r[0] + (int)(45 * s),r[1] + hdr / 2 - (int)(12 * s),
              (int)MathRound(16.5 * s));
  }

void PU_TickCountdown()
  {
   long now = (long)TimeCurrent();
   int period_s = (int)Period() * 60;
   if(period_s <= 0) period_s = 60;
   datetime bt = 0;
   if(Period() == PERIOD_W1)
     {
      int dow = TimeDayOfWeek(TimeCurrent());
      int back = (dow == 0) ? 6 : (dow - 1);
      bt = TimeCurrent() - (datetime)(back * 86400 + (int)(now % 86400));
     }
   else if(Period() == PERIOD_D1 || Period() == PERIOD_MN1)
     {
      bt = iTime(Symbol(),Period(),0);
      int approx = (Period() == PERIOD_D1) ? 86400 : 2592000;
      if(bt <= 0) bt = (datetime)(now - (now % approx));
     }
   else
      bt = (datetime)(now - (now % period_s));

   int left = period_s - (int)(TimeCurrent() - bt);
   if(bt <= 0) left = 0;
   if(left < 0) left = 0;
   if(left > period_s) left = period_s;
   if(period_s >= 3600)
      g_pu_cd_text = StringFormat("%02d:%02d:%02d",left / 3600,(left % 3600) / 60,left % 60);
   else
      g_pu_cd_text = StringFormat("%02d:%02d",left / 60,left % 60);
  }

//==================================================================
// 16. INTERACTION
//==================================================================
bool PU_Hit4(int x,int y,int w,int h,int mx,int my)
  {
   //--- an empty rect is "not there". Removed controls are zeroed to 0,0,0,0
   //--- and a click at exactly (0,0) must not resurrect them.
   if(w <= 0 || h <= 0) return(false);
   return(mx >= x && mx < x + w && my >= y && my < y + h);
  }

int PU_HitDock(int mx,int my)
  {
   for(int i = 0; i < PU_DOCK_N; i++)
      if(PU_Hit4(L_dock_btn[i][0],L_dock_btn[i][1],L_dock_btn[i][2],L_dock_btn[i][3],mx,my))
         return(i);
   return(-1);
  }

int PU_HitTF(int mx,int my)
  {
   for(int i = 0; i < PU_TF_N; i++)
      if(PU_Hit4(L_tf_chip[i][0],L_tf_chip[i][1],L_tf_chip[i][2],L_tf_chip[i][3],mx,my))
         return(i);
   return(-1);
  }

void PU_SetHover(string name,bool on)
  {
   if(ObjectFind(0,name) < 0) return;
   ObjectSetInteger(0,name,OBJPROP_STATE,false);
  }

bool PU_Action(string key)
  {
   //---- timeframe chips ------------------------------------------------
   for(int i = 0; i < PU_TF_N; i++)
     {
      if(key == "tf" + IntegerToString(i))
        {
         ChartSetSymbolPeriod(0,Symbol(),(ENUM_TIMEFRAMES)PU_TF_PERIOD[i]);
         return(true);
        }
     }

   //---- dock commands ---------------------------------------------------
   if(key == "dock0") { CloseAllPositionsAndOrders(); SyncClosedTradeEquityCurve(true); PU_Render(); return(true); }
   if(key == "dock1") { ClosePositionsByType(OP_BUY);  SyncClosedTradeEquityCurve(true); PU_Render(); return(true); }
   if(key == "dock2") { ClosePositionsByType(OP_SELL); SyncClosedTradeEquityCurve(true); PU_Render(); return(true); }
   if(key == "dock3") { DeleteAllPendingOrders(); PU_Render(); return(true); }
   if(key == "dock4") { ApplyBreakevenAll(); PU_Render(); return(true); }
   if(key == "dock5") { ApplyTrailingAll(); PU_Render(); return(true); }
   if(key == "dock6") { m_user_paused = true;  PU_BuildStatic(); PU_Render(); return(true); }
   if(key == "dock7") { m_user_paused = false; PU_BuildStatic(); PU_Render(); return(true); }
   if(key == "dock8") { ResetHaltAndResumeTrading(); g_trading_stopped = false; PU_BuildStatic(); PU_Render(); return(true); }

   //---- profit analyser chips (analytics window) ------------------------
   for(int c = 0; c < PU_PA_CHIPS; c++)
      if(key == "paChip" + IntegerToString(c))
        {
         g_pu_pa_chip = c;
         PU_BuildStatic();
         PU_Render();
         return(true);
        }

   //---- equity period buttons ------------------------------------------
   for(int e = 0; e < PU_EQ_BTNS; e++)
      if(key == "eqBtn" + IntegerToString(e))
        {
         if(e == 2) m_eq_show_hwm = !m_eq_show_hwm;
         else       g_pu_eq_btn = e;
         PU_BuildStatic();
         PU_Render();
         return(true);
        }

   //---- chart tools -----------------------------------------------------
   if(key == "tool0")
     { g_pu_show_grid = !g_pu_show_grid; ChartSetInteger(0,CHART_SHOW_GRID,g_pu_show_grid); return(true); }
   if(key == "tool1") { g_pu_show_orders = !g_pu_show_orders; PU_DrawChartLevels(); return(true); }
   if(key == "tool2")
     {
      m_show_swing_lines = !m_show_swing_lines;
      if(!m_show_swing_lines) ObjectsDeleteAll(0,SWING_PREFIX);
      else RenderSwingLines();
      PU_BuildStatic();
      PU_Render();
      return(true);
     }
   if(key == "tool3") { ChartSetInteger(0,CHART_SCALEFIX,!ChartGetInteger(0,CHART_SCALEFIX,0)); return(true); }

   //---- chart header controls ------------------------------------------
   if(key == "expand" || key == "eqExpand")
     {
      ChartSetInteger(0,CHART_SHOW_PRICE_SCALE,!ChartGetInteger(0,CHART_SHOW_PRICE_SCALE,0));
      PU_BuildStatic();
      PU_Render();
      return(true);
     }
   if(key == "gear")
     {
      // open the EA properties dialog
      if(!IsTesting() && !IsOptimization()) ChartSetInteger(0,CHART_BRING_TO_TOP,true);
      return(true);
     }
   if(key == "zoom" || key == "replay")
     {
      PU_BuildStatic();
      PU_Render();
      return(true);
     }

   //---- close affordances ----------------------------------------------
   if(key == "closeRisk" || key == "closeTrades") return(true);

   return(false);
  }

//--- Set false to silence the click diagnostics in the Experts log.
bool g_pu_trace_clicks = true;

bool PU_OnEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(g_pu_trace_clicks && (id == CHARTEVENT_CLICK || id == CHARTEVENT_OBJECT_CLICK))
     {
      PrintFormat("GX9 click: id=%d obj='%s' lparam=%d dparam=%d cache=(%d,%d)",
                  id,sparam,(int)lparam,(int)dparam,g_pu_mx,g_pu_my);
     }
   //---- hover feedback (dock + command bar) ---------------------------
   if(id == CHARTEVENT_MOUSE_MOVE)
     {
      int mx = (int)lparam;
      int my = (int)dparam;
      g_pu_mx = mx; g_pu_my = my;
      int dh = PU_HitDock(mx,my);
      int ch2 = PU_HitTF(mx,my);
      bool down = (GetTickCount() - g_pu_click_ms < 220) ? g_pu_press_idx : -1;
      if(dh != g_pu_dock_hover || ch2 != g_pu_cmdb_hover || down != g_pu_dock_press)
        {
         g_pu_dock_hover = dh;
         g_pu_cmdb_hover = ch2;
         g_pu_dock_press = down;
         PU_DrawDockStates(g_pu_s);
         ChartRedraw(0);
        }
      return(false);
     }

   //---- raw chart click: hit-test our own rectangles ------------------
   //--- BUILD r8: `CHARTEVENT_CLICK` is only delivered when the click does NOT
   //--- land on a chart object. Every dashboard bitmap is HIDDEN+SELECTABLE
   //--- false, so a click on a panel is swallowed before it reaches us and
   //--- NOTHING fired - "the buttons don't work". `OBJECT_CLICK` is also
   //--- unusable for the same reason. Route both events through the same
   //--- rectangle hit-test instead.
   if(id == CHARTEVENT_CLICK || id == CHARTEVENT_OBJECT_CLICK)
     {
      //--- OBJECT_CLICK names the object that was clicked in sparam. That is
      //--- far more reliable than trusting lparam/dparam, and it tells us
      //--- WHICH panel bitmap was hit. Try it first, fall back to the rects.
      if(id == CHARTEVENT_OBJECT_CLICK && StringFind(sparam,PU_PFX) == 0)
        {
         string ok = StringSubstr(sparam,StringLen(PU_PFX));
         //--- panel names map to the control they own
         if(StringFind(ok,"dock") == 0)
           {
            int di = (int)StringToInteger(StringSubstr(ok,4));
            if(di >= 0 && di < PU_DOCK_N)
              {
               g_pu_press_idx  = di;
               g_pu_click_ms   = GetTickCount();
               g_pu_dock_press = di;
               PU_DrawDockStates(g_pu_s);
               return(PU_Action("dock" + IntegerToString(di)));
              }
           }
         if(StringFind(ok,"tfchip") == 0)
           {
            int ti = (int)StringToInteger(StringSubstr(ok,6));
            if(ti >= 0 && ti < PU_TF_N) return(PU_Action("tf" + IntegerToString(ti)));
           }
         if(StringFind(ok,"pachip") == 0)
           {
            int pi = (int)StringToInteger(StringSubstr(ok,6));
            if(pi >= 0 && pi < PU_PA_CHIPS) return(PU_Action("paChip" + IntegerToString(pi)));
           }
         if(StringFind(ok,"eqbtn") == 0)
           {
            int ei = (int)StringToInteger(StringSubstr(ok,5));
            if(ei >= 0 && ei < PU_EQ_BTNS) return(PU_Action("eqBtn" + IntegerToString(ei)));
           }
         if(StringFind(ok,"tool") == 0)
           {
            int oi = (int)StringToInteger(StringSubstr(ok,4));
            if(oi >= 0 && oi < PU_TOOL_N) return(PU_Action("tool" + IntegerToString(oi)));
           }
         if(StringFind(ok,"eqexpand") == 0) return(PU_Action("eqExpand"));
         if(StringFind(ok,"gear") == 0)     return(PU_Action("gear"));
         if(StringFind(ok,"replay") == 0)   return(PU_Action("replay"));
        }
      //--- Where did the click happen? OBJECT_CLICK does not always carry a
      //--- trustworthy mouse position, so use the cursor cached from the last
      //--- MOUSE_MOVE (which always precedes a click) and only fall back to
      //--- the event parameters when that cache is empty.
      int cx = (int)lparam, cy = (int)dparam;
      if(g_pu_mx >= 0 && g_pu_my >= 0)
        {
         //--- a click is always within a few px of the last move
         if(cx <= 0 && cy <= 0) { cx = g_pu_mx; cy = g_pu_my; }
         else if(MathAbs(cx - g_pu_mx) > 4 || MathAbs(cy - g_pu_my) > 4)
           { cx = g_pu_mx; cy = g_pu_my; }
        }
      int d = PU_HitDock(cx,cy);
      if(d >= 0)
        {
         g_pu_press_idx = d;             // painted as "pressed" for 220 ms
         g_pu_click_ms  = GetTickCount();
         g_pu_dock_press = d;
         PU_DrawDockStates(g_pu_s);
         return(PU_Action("dock" + IntegerToString(d)));
        }
      int t = PU_HitTF(cx,cy);
      if(t >= 0) return(PU_Action("tf" + IntegerToString(t)));
      for(int i2 = 0; i2 < PU_TOOL_N; i2++)
         if(PU_Hit4(L_tool[i2][0],L_tool[i2][1],L_tool[i2][2],L_tool[i2][3],cx,cy))
            return(PU_Action("tool" + IntegerToString(i2)));
      for(int c2 = 0; c2 < PU_PA_CHIPS; c2++)
         if(PU_Hit4(L_pa_chip[c2][0],L_pa_chip[c2][1],L_pa_chip[c2][2],L_pa_chip[c2][3],cx,cy))
            return(PU_Action("paChip" + IntegerToString(c2)));
      for(int e2 = 0; e2 < PU_EQ_BTNS; e2++)
         if(PU_Hit4(L_eq_btn[e2][0],L_eq_btn[e2][1],L_eq_btn[e2][2],L_eq_btn[e2][3],cx,cy))
            return(PU_Action("eqBtn" + IntegerToString(e2)));
      if(PU_Hit4(L_eq_expand[0],L_eq_expand[1],L_eq_expand[2],L_eq_expand[3],cx,cy))
         return(PU_Action("eqExpand"));
      if(PU_Hit4(L_gear[0],L_gear[1],L_gear[2],L_gear[3],cx,cy))    return(PU_Action("gear"));
      if(PU_Hit4(L_expand[0],L_expand[1],L_expand[2],L_expand[3],cx,cy)) return(PU_Action("expand"));
      if(PU_Hit4(L_zoom[0],L_zoom[1],L_zoom[2],L_zoom[3],cx,cy))    return(PU_Action("zoom"));
      if(PU_Hit4(L_replay[0],L_replay[1],L_replay[2],L_replay[3],cx,cy)) return(PU_Action("replay"));
      return(false);
     }

   //---- hotspot buttons (the real click targets) ----------------------
   if(id == CHARTEVENT_OBJECT_CLICK && StringFind(sparam,PU_HOT_PFX) == 0)
     {
      string hk = StringSubstr(sparam,StringLen(PU_HOT_PFX));
      //--- dock needs the press animation, everything else maps straight
      if(StringFind(hk,"dock") == 0)
        {
         int di = (int)StringToInteger(StringSubstr(hk,4));
         if(di >= 0 && di < PU_DOCK_N)
           {
            g_pu_press_idx  = di;
            g_pu_click_ms   = GetTickCount();
            g_pu_dock_press = di;
            PU_DrawDockStates(g_pu_s);
            return(PU_Action("dock" + IntegerToString(di)));
           }
         return(false);
        }
      //--- normalise hotspot names to the keys PU_Action() already knows
      if(StringFind(hk,"pachip") == 0)
         return(PU_Action("paChip" + StringSubstr(hk,6)));
      if(StringFind(hk,"eqbtn") == 0)
         return(PU_Action("eqBtn" + StringSubstr(hk,5)));
      if(StringFind(hk,"tf") == 0)
         return(PU_Action("tf" + StringSubstr(hk,2)));
      if(StringFind(hk,"tool") == 0)
         return(PU_Action("tool" + StringSubstr(hk,4)));
      return(PU_Action(hk));
     }

   if(id != CHARTEVENT_OBJECT_CLICK) return(false);
   if(StringFind(sparam,PU_PFX) != 0) return(false);

   string key = StringSubstr(sparam,StringLen(PU_PFX));

   //---- text labels "t_xxx" own a hit region too ----------------------
   if(StringFind(key,"t_") == 0)
      key = StringSubstr(key,2);

   //---- text labels sharing a prefix (e.g. "dock3_0") map to hitboxes
   if(StringFind(key,"_") > 0 && StringFind(key,"dock") == 0)
      key = StringSubstr(key,0,StringFind(key,"_"));
   if(StringFind(key,"tr") == 0 || StringFind(key,"sr") == 0 ||
      StringFind(key,"pf") == 0 || StringFind(key,"eqY") == 0 ||
      StringFind(key,"eqX") == 0 || StringFind(key,"tel") == 0 ||
      StringFind(key,"kp") == 0 || StringFind(key,"aL") == 0 ||
      StringFind(key,"aV") == 0 || StringFind(key,"rLbl") == 0 ||
      StringFind(key,"rVal") == 0 || StringFind(key,"rG") == 0 ||
      StringFind(key,"brand") == 0 || StringFind(key,"account") == 0 ||
      StringFind(key,"riskT") == 0 || StringFind(key,"tradesT") == 0 ||
      StringFind(key,"paTitle") == 0 || StringFind(key,"perfT") == 0 ||
      StringFind(key,"eqTitle") == 0 || StringFind(key,"eqLeg") == 0 ||
      StringFind(key,"chartSym") == 0 || StringFind(key,"chartTitle") == 0 ||
      StringFind(key,"replayTxt") == 0 || StringFind(key,"tool") == 0 ||
      StringFind(key,"tf") == 0 || StringFind(key,"stH") == 0 ||
      StringFind(key,"kpiHint") == 0)
      return(false);
   if(StringFind(key,"st") == 0 && StringLen(key) > 2) return(false);

   return(PU_Action(key));
  }


//==================================================================
// 17. DOCK BUTTON STATES (idle / hover / pressed / disabled)
//==================================================================
bool PU_DockEnabled(int i)
  {
   //--- a command is "disabled" when it would be a no-op right now
   switch(i)
     {
      case 0: return(OrdersTotal() > 0);
      case 1: case 2: return(OrdersTotal() > 0);
      case 3: return(OrdersTotal() > 0);
      case 4: case 5: return(OrdersTotal() > 0);
      case 6: return(!m_user_paused);
      case 7: return(m_user_paused);
      case 8: return(m_daily_halted || m_total_halted || g_trading_stopped);
     }
   return(true);
  }

void PU_DrawDockStates(double s)
  {
   int r[4]; ArrayCopy(r,L_dock);
   //--- the pressed look expires 220 ms after the click, no mouse move needed
   g_pu_dock_press = ((GetTickCount() - g_pu_click_ms) < 220) ? g_pu_press_idx : -1;
   int state = g_pu_dock_hover * 10 + (g_pu_dock_press + 1) * 1000;
   for(int i = 0; i < PU_DOCK_N; i++) state += PU_DockEnabled(i) ? 1 : 7;
   if(state == g_pu_dock_state && ObjectFind(0,PU_PFX + "dock") >= 0) return;
   g_pu_dock_state = state;

   PU_Alloc(r[2],r[3]);
   PU_PanelSkin(0,0,r[2],r[3],(int)MathRound(11 * s),2,0,0.60,C'17,19,23',C'17,19,23');
   PU_RFrame(2,2,r[2] - 4,r[3] - 4,(int)MathRound(10 * s),C'40,42,48',C'26,28,32',C'20,22,26',220);
   for(int b = 0; b < PU_DOCK_N; b++)
     {
      int bx = L_dock_btn[b][0] - r[0], by = L_dock_btn[b][1] - r[1];
      bool en   = PU_DockEnabled(b);
      bool hov  = (g_pu_dock_hover == b);
      bool down = (g_pu_dock_press == b);
      if(!en)
        {
         //--- disabled: desaturated well, no glow, no rim light
         PU_RRect(bx,by,L_dock_btn[b][2],L_dock_btn[b][3],(int)MathRound(10 * s),
                  C'24,26,30',C'17,18,21',clrNONE,false);
         PU_RFrame(bx,by,L_dock_btn[b][2],L_dock_btn[b][3],(int)MathRound(10 * s),
                   C'52,55,62',C'38,41,47',C'28,30,34',225);
        }
      else
        {
         PU_ButtonSkin(bx,by,L_dock_btn[b][2],L_dock_btn[b][3],(int)MathRound(10 * s),
                       PU_DOCK_BASE[b],PU_DOCK_GLOW[b],hov || down);
         if(down)   //--- pressed: darken the face and drop the highlight 1px
           {
            PU_HLine(bx + 2,bx + L_dock_btn[b][2] - 3,by + 1,C'0,0,0',110);
            PU_HLine(bx + 2,bx + L_dock_btn[b][2] - 3,by + L_dock_btn[b][3] - 2,C'0,0,0',70);
           }
        }
      int cxb = bx + L_dock_btn[b][2] / 2;
      int isz = (int)(24 * s);
      int iy = by + (int)(7 * s) + (down ? 1 : 0);
      color gl = en ? PU_DOCK_GLOW[b] : C'96,101,110';
      if(b == 0) I_BigX(cxb - isz / 2,iy,isz,gl);
      if(b == 1 || b == 2) I_Cart(cxb - isz / 2,iy,isz,gl);
      if(b == 3) I_Trash(cxb - isz / 2,iy,isz,gl);
      if(b == 4) I_Scale(cxb - isz / 2,by + (int)(11 * s),isz,gl);
      if(b == 5) I_Trail(cxb - isz / 2,iy,isz,gl);
      if(b == 6) I_Pause(cxb - isz / 2,by + (int)(11 * s),isz,gl);
      if(b == 7) I_Play(cxb - isz / 2,by + (int)(11 * s),isz,gl);
      if(b == 8) I_Power(cxb - isz / 2,by + (int)(11 * s),isz,gl);
     }
   PU_Publish(PU_PFX + "dock",r[0],r[1],r[2],r[3]);

   //--- captions are labels: recolour them for the disabled state
   for(int d = 0; d < PU_DOCK_N; d++)
     {
      bool en2 = PU_DockEnabled(d);
      color tc = en2 ? ((g_pu_dock_hover == d) ? PU_GOLD_HI : PU_TXT_HI) : PU_TXT_DIM;
      int fs   = (int)MathRound(12.5 * s);
      int fmin = (int)MathRound(9.0 * s);
      if(fmin < 8) fmin = 8;
      int maxw = L_dock_btn[d][2] - (int)(10 * s);

      //--- an explicit "\n" in the caption forces the break
      string l1, l2;
      string raw = PU_DOCK_TXT[d];
      int nl = StringFind(raw,"\n");
      if(nl >= 0) { l1 = StringSubstr(raw,0,nl); l2 = StringSubstr(raw,nl + 1); }
      else        { l1 = raw; l2 = ""; }

      //--- if the single line cannot fit at a legible size, break on a space
      if(StringLen(l2) == 0 && PU_TextW(l1,fs,PU_FONT) > maxw)
        {
         string s1, s2;
         PU_SplitCaption(l1,s1,s2);
         if(StringLen(s2) > 0 && PU_TextW(s1,fs,PU_FONT) <= maxw)
           { l1 = s1; l2 = s2; }
        }

      //--- draw 1 or 2 lines, right up against the bottom of the button
      int bt = L_dock_btn[d][1] + L_dock_btn[d][3];
      if(StringLen(l2) > 0)
        {
         PU_TxtFitFloor("dock" + IntegerToString(d) + "_0",l1,
                        L_dock_btn[d][0] + L_dock_btn[d][2] / 2,bt - (int)(36 * s),
                        tc,fs,maxw,fmin,true,PU_FONT,ANCHOR_UPPER);
         PU_TxtFitFloor("dock" + IntegerToString(d) + "_1",l2,
                        L_dock_btn[d][0] + L_dock_btn[d][2] / 2,bt - (int)(22 * s),
                        tc,fs,maxw,fmin,true,PU_FONT,ANCHOR_UPPER);
        }
      else
        {
         PU_TxtFitFloor("dock" + IntegerToString(d) + "_0",l1,
                        L_dock_btn[d][0] + L_dock_btn[d][2] / 2,bt - (int)(27 * s),
                        tc,fs,maxw,fmin,true,PU_FONT,ANCHOR_UPPER);
         ObjectDelete(0,PU_PFX + "t_dock" + IntegerToString(d) + "_1");
        }
     }
  }

//==================================================================
// 18. PAGE BACKDROP (obsidian desk + warm floor bloom + cool ceiling)
//     One full-chart ARGB bitmap whose middle is fully transparent, so
//     the native candles stay visible underneath the panel layer.
//==================================================================
void PU_DrawPageBackdrop()
  {
   int W = (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   int H = (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   if(W < 64 || H < 64) return;

   g_pu_bw = W;
   g_pu_bh = H;
   if(ArraySize(g_pu_buf) < W * H) ArrayResize(g_pu_buf,W * H);
   int total = W * H;
   for(int i = 0; i < total; i++) g_pu_buf[i] = PU_ArgbC(PU_BG_PAGE,255);

   //--- warm floor bloom (approximates the preview's bottom glow)
   int floor_h = (int)(H * 0.20);
   if(floor_h < 40) floor_h = 40;
   for(int k = 0; k < floor_h; k++)
     {
      double t = (double)k / (double)floor_h;
      int a = (int)(52.0 * MathPow(1.0 - t,2.4));
      if(a <= 0) continue;
      int y = H - 1 - k;
      for(int x = 0; x < W; x++) g_pu_buf[y * W + x] = PU_Argb((uchar)a,255,168,64);
     }

   //--- cool ceiling wash
   int ceil_h = (int)(H * 0.10);
   if(ceil_h < 24) ceil_h = 24;
   for(int k2 = 0; k2 < ceil_h; k2++)
     {
      double t2 = (double)k2 / (double)ceil_h;
      int a2 = (int)(20.0 * MathPow(1.0 - t2,2.0));
      if(a2 <= 0) continue;
      for(int x2 = 0; x2 < W; x2++) g_pu_buf[k2 * W + x2] = PU_Argb((uchar)a2,150,162,186);
     }

   //--- punch the plot window: everything else is an opaque desk
   if(L_plot[2] > 8 && L_plot[3] > 8)
     {
      //--- NOTE: the plot window used to be punched transparent here so the
      //--- native candles showed through. That is what the user kept seeing:
      //--- "always the real chart in the background". The dashboard now
      //--- rasterises its own candles (PU_VirtualChart), so this desk stays
      //--- fully opaque and nothing of the terminal chart can bleed in.
      ;
     }

   string res = "::GX9P_BG_" + IntegerToString(ChartID());
   if(!ResourceCreate(res,g_pu_buf,(uint)W,(uint)H,0,0,(uint)W,
                      COLOR_FORMAT_ARGB_NORMALIZE))
      return;
   PU_RegRes(res);
   string nm = PU_PFX + "backdrop";
   if(ObjectFind(0,nm) < 0)
     {
      ObjectCreate(0,nm,OBJ_BITMAP_LABEL,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_BACK,true);      // behind everything
      //--- CRITICAL: this label covers the ENTIRE chart. If it is selectable
      //--- it becomes the top hit-target for every pixel of the window, so no
      //--- button behind it can ever receive a click. It must stay
      //--- non-selectable and furthest back.
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,false);
     }
   ObjectSetInteger(0,nm,OBJPROP_ZORDER,-100);
   ObjectSetString(0,nm,OBJPROP_BMPFILE,0,res);
   ObjectSetString(0,nm,OBJPROP_BMPFILE,1,res);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,0);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,0);
   ObjectSetInteger(0,nm,OBJPROP_XSIZE,W);
   ObjectSetInteger(0,nm,OBJPROP_YSIZE,H);
   g_pu_bg_w = W;
   g_pu_bg_h = H;
  }

//==================================================================
// 19. LIVE PRICE AXIS + TIME AXIS INSIDE THE CHART BEZEL
//     The native right-hand scale is hidden (chart shifted right), so the
//     dashboard paints its own ruler with ChartTimePriceToXY().
//==================================================================
void PU_DrawPriceAxis(double s)
  {
   if(ArraySize(Close) < 2 || L_plot[3] < 30) return;

   int x_plot_r = L_plot[0] + L_plot[2];          // right edge of the plot window
   int y_top    = L_plot[1];
   int y_bot    = L_plot[1] + L_plot[3];

   //--- the price window is the one the virtual chart rasterised, so the
   //--- ruler ticks line up with the candles exactly
   double hi = g_pu_vc_hi, lo = g_pu_vc_lo;
   if(hi <= lo)
     {
      int bars = MathMin(300,Bars);
      if(bars < 2) return;
      hi = High[iHighest(Symbol(),0,MODE_HIGH,bars,0)];
      lo = Low[iLowest(Symbol(),0,MODE_LOW,bars,0)];
     }
   if(hi <= lo) { hi = High[0]; lo = Low[0]; }
   if(hi <= lo) return;

   //--- "nice" step: 1/2/5 x 10^n
   double raw = (hi - lo) / 5.0;
   double mag = MathPow(10.0,MathFloor(MathLog(raw) / MathLog(10.0)));
   double norm = raw / mag;
   double step = mag * ((norm <= 1.5) ? 1.0 : ((norm <= 3.5) ? 2.0 : ((norm <= 7.5) ? 5.0 : 10.0)));
   if(step <= 0.0) step = Point * 10.0;

   int fs = (int)MathRound(11.5 * s);
   if(fs < 8) fs = 8;
   //--- decimals follow the tick step, never the raw Digits. Gold quotes are
   //--- 3-digit, so DoubleToString(p,Digits) printed "3800.000" - 8 glyphs
   //--- that overflowed the 62*s ruler and were clipped by the panel edge.
   int pd = 0;
   if(step < 1.0)   pd = 1;
   if(step < 0.1)   pd = 2;
   if(step < 0.01)  pd = 3;
   int k = 0;
   int last_y = -1000;
   double first = MathCeil(lo / step) * step;
   for(double p = first; p <= hi && k < 12; p += step)
     {
      //--- map price -> row inside the plot rect (same transform the
      //--- raster used), then offset into the full chart rect
      int rel = (int)((hi - p) / (hi - lo) * (double)(L_plot[3] - 1));
      if(rel < 4 || rel > L_plot[3] - 8) continue;
      int abs_y = L_plot[1] + rel;
      if(MathAbs(abs_y - last_y) < 13) continue;    // 13px collision guard
      last_y = abs_y;
      PU_TxtA("axP" + IntegerToString(k),DoubleToString(p,pd),
              L_axis[0] + L_axis[2] - (int)MathRound(7 * s),abs_y - (int)MathRound(7 * s),
              PU_TXT_MUT,fs,false,PU_MONO,ANCHOR_RIGHT_UPPER);
      k++;
     }
   for(int c = k; c < 12; c++) ObjectDelete(0,PU_PFX + "t_axP" + IntegerToString(c));

   //--- time axis under the plot -------------------------------------
   //--- Coordinates now come from the virtual chart's own bar mapping, not
   //--- from ChartTimePriceToXY(): the bitmap is its own coordinate space.
   int n_t = 4;
   int nb  = (g_pu_vc_drawn > 1) ? g_pu_vc_drawn : 0;
   int ty  = L_plot[1] + L_plot[3];
   if(nb > 1)
     {
      //--- g_pu_vc_first is the LARGEST (oldest) index, drawn at the LEFT.
      //--- Walk it downward as x grows, so the stamps read chronologically.
      int k_left4  = g_pu_vc_first;
      int k_right4 = MathMax(0,k_left4 - (nb - 1));
      int drawn = 0;
      for(int t2 = 0; t2 < n_t; t2++)
        {
         int bk = k_left4 - (int)((double)(nb - 1) * (double)t2 / (double)(n_t - 1) + 0.5);
         if(bk < 0) bk = 0;
         if(bk > Bars - 1) bk = Bars - 1;
         int x4 = L_plot[0] + (int)((double)L_plot[2] * (double)t2 / (double)(n_t - 1) + 0.5);
         ENUM_ANCHOR_POINT an2 = (t2 == 0) ? ANCHOR_LEFT_UPPER
                                          : ((t2 == n_t - 1) ? ANCHOR_RIGHT_UPPER : ANCHOR_UPPER);
         int maxw2 = (int)((double)L_plot[2] / 3.5);
         PU_TxtFit("axT" + IntegerToString(drawn),
                   TimeToString(Time[bk],TIME_DATE | TIME_MINUTES),
                   x4,ty + (int)MathRound(5 * s),PU_TXT_MUT,
                   (int)MathRound(11.5 * s),maxw2,false,PU_FONT,an2);
         drawn++;
        }
      for(int c2 = drawn; c2 < n_t; c2++) ObjectDelete(0,PU_PFX + "t_axT" + IntegerToString(c2));
     }
   else
     {
      for(int c3 = 0; c3 < 4; c3++) ObjectDelete(0,PU_PFX + "t_axT" + IntegerToString(c3));
     }
  }


//+------------------------------------------------------------------+
//|  GOLD X9 - PREMIUM UI ADAPTER (v5.44 ARCTIC -> PREMIUM)           |
//|                                                                   |
//|  The whole visual system lives in                           |
//|      MQL4/Include/Gold_X9_UI_Premium.mqh                          |
//|                                                                   |
//|  This block only adapts the EA's historical UI entry points:      |
//|      Arctic_Init()            -> PU_Init() + first paint          |
//|      Arctic_RenderAll()       -> PU_Render()                      |
//|      Arctic_RenderCountdown() -> clock / candle countdown pass    |
//|      Arctic_HandleEvent()     -> PU_OnEvent()                     |
//|      Arctic_CleanAllObjects() -> PU_Clean()                       |
//|                                                                   |
//|  No trading logic is touched: signals, risk maths, order           |
//|  execution, lot sizing, SL/TP, trailing, break-even, strategy      |
//|  identifiers and identifiers of magic numbers are untouched.       |
//+------------------------------------------------------------------+


//--- g_trading_stopped lives in the UI include (it is a UI/state flag).
//--- The trading core only *reads* it, so ownership moves with the UI.

void Arctic_Init()
  {
   g_trading_stopped = false;
   if(!IsTesting() && !IsOptimization() && GlobalVariableCheck(m_gv_prefix + "STOP"))
      g_trading_stopped = (GlobalVariableGet(m_gv_prefix + "STOP") > 0.5);
   m_user_paused = g_trading_stopped;

   PU_Init();
   EventSetTimer(1);
   PU_TickCountdown();
   PU_Render();
  }

void Arctic_RenderAll()
  {
   if(IsTesting() && !IsVisualMode()) return;   // no GUI work in pure optimisation
   PU_Render();
   //--- keep the native plot framed inside the bezel after every rebuild
   ApplyPremiumChartFraming();
   ChartRedraw(0);
  }

void Arctic_RenderCountdown()
  {
   PU_TickCountdown();
   if(!g_pu_built) return;

   //--- This runs once per second from OnTimer. It must touch ONLY the two
   //--- labels that actually change (clock, countdown) and place them with the
   //--- SAME layout the static pass uses. The old version re-derived x from a
   //--- hardcoded adv[5] table that no longer matched the derived cell widths,
   //--- so both labels jumped sideways on every timer tick.
   double s = g_pu_s;
   int r[4];
   ArrayCopy(r, L_tele);
   PU_LayoutTelemetry(s);
   int cfs = g_tele_vfs;

   PU_TxtFitFloor("telV0", TimeToString(TimeCurrent(), TIME_SECONDS),
                  g_tele_x[0] + g_tele_cellw[0] - (int)(8 * s),
                  r[1] + (int)(40 * s), PU_TXT_HI, cfs,
                  g_tele_cellw[0] - (int)(16 * s), (int)MathRound(10 * s),
                  true, PU_MONO, ANCHOR_RIGHT_UPPER);
   PU_TxtFitFloor("telV4", g_pu_cd_text,
                  g_tele_x[4] + g_tele_cellw[4] - (int)(8 * s),
                  r[1] + (int)(40 * s), PU_TXT_HI, cfs,
                  g_tele_cellw[4] - (int)(16 * s), (int)MathRound(10 * s),
                  true, PU_MONO, ANCHOR_RIGHT_UPPER);
   ChartRedraw(0);
  }

bool Arctic_HandleEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   return PU_OnEvent(id, lparam, dparam, sparam);
  }

void Arctic_CleanAllObjects()
  {
   PU_Clean();
   ChartRedraw(0);
  }
