// GOLD X9 EA v5.44 ARCTIC/PREMIUM - BUILD r12 (2026-12-10) - chart interactivity restored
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

#include <Gold_X9_UI_Premium.mqh>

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
