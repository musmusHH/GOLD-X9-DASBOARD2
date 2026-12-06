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
#property description "BUILD 5.44 - ARCTIC MINIMAL dashboard (Model #10), STOP TRADING switch, MAGIC 777777"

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
extern int              InpMagicNumber         = 777777;         // EA Base Magic Number (ARCTIC UI)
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
#define EQ_BMP_W         462
#define EQ_BMP_H         168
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
uint              m_eq_pixels[];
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

//--- ARCTIC UI forward declarations
bool Arctic_HandleEvent(const int id,const long &lparam,const double &dparam,const string &sparam);
void Arctic_Init();
void Arctic_RenderAll();
void Arctic_RenderCountdown();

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

   m_gv_prefix        = StringFormat("GX9_%d_%s_%d_", AccountNumber(), Symbol(), InpMagicNumber);
   m_eq_res_name      = "::GoldX9_Eq_" + IntegerToString(ChartID()) + "_" + IntegerToString(InpMagicNumber);
   m_show_swing_lines = InpShowSwingLines;

   //--- Clean any stale GUI / chart objects from previous versions
   ObjectsDeleteAll(0, GUI_PREFIX);
   ObjectsDeleteAll(0, GUI_EQ_PREFIX);
   ObjectsDeleteAll(0, GUI_PA_PREFIX);

   ArrayResize(m_eq_pixels, EQ_BMP_W * EQ_BMP_H);
   EqClearCanvas(EqMakeARGB(255, 24, 30, 42));

   LoadOrInitEquityState();
   InitSubStrategies();
   ApplyAnalysisFilters();
   InitCompoundLadder();
   ResetRuntimeCache();
   SeedEquityHistory();

   m_last_chart_w = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   m_last_chart_h = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   m_lay_bot      = 0;                 // force the shared layout to be computed
   LayoutRecalc();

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

   if(InpUseImageSkin)
      Print("Gold X9 ARCTIC icons -> MQL4\\Images\\", InpSkinFolder, "\\icon_*.bmp  (vector fallback if missing)");
   else
      Print("Gold X9 ARCTIC icons -> in-code vector icons.");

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
   ObjectsDeleteAll(0, GUI_EQ_PREFIX);
   ObjectsDeleteAll(0, GUI_PA_PREFIX);
   ObjectsDeleteAll(0, CD_PREFIX);
   ObjectsDeleteAll(0, SWING_PREFIX);
   ObjectsDeleteAll(0, "GX9A_");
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
   if(cw > 0 && ch > 0 && (cw != m_lay_cw || ch != m_lay_ch || PriceScaleWidth() != m_lay_scale))
     {
      LayoutRecalc();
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
//| Apply TradingView Slate Pro MT4 Chart Theme                      |
//+------------------------------------------------------------------+
void ApplySlateChartTheme()
  {
   ChartSetInteger(0, CHART_MODE, CHART_CANDLES);
   ChartSetInteger(0, CHART_SHOW_GRID, false);
   ChartSetInteger(0, CHART_AUTOSCROLL, true);
   ChartSetInteger(0, CHART_SHIFT, true);
   ChartSetInteger(0, CHART_FOREGROUND, false);

   color bg   = C'18,22,31';    // #12161F ARCTIC charcoal
   color fg   = C'126,139,163'; // #7E8BA3 scale labels
   color grid = C'30,40,58';    // subtle grid
   color bull = C'0,232,143';   // #00E88F bull
   color bear = C'255,59,92';   // #FF3B5C bear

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
         LayoutRecalc();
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
int PriceScaleWidth()
  {
   double ref = (Bid > 0.0 ? Bid : Close[0]);
   if(ref <= 0.0) return 62;
   int w = (int)(StringLen(DoubleToString(ref, Digits)) * 7.0) + 22;
   if(w < 46) w = 46;
   if(w > 96) w = 96;
   return w;
  }

void LayoutRecalc()
  {
   int cw_raw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int ch     = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(cw_raw <= 0) cw_raw = 1280;
   if(ch <= 0)     ch = 760;
   int scale_w = PriceScaleWidth();
   m_lay_scale = scale_w;
   m_lay_cw    = cw_raw;
   m_lay_ch    = ch;
   int cw = cw_raw - InpEqPanelMarginX;
   if(cw < 600) cw = 600;

   //--- the common bottom line: chart bottom (margin input, default 0)
   m_lay_bot = ch - InpEqPanelMarginY;
   if(m_lay_bot < 360) m_lay_bot = ch;
   if(m_lay_bot < 360) m_lay_bot = 360;

   //--- main panel: width 420 (ARCTIC), frame extended down to that line
   m_lay_hud_h = m_lay_bot - InpPanelY;
   if(m_lay_hud_h < 560)
      m_lay_hud_h = 560;

   //--- equity panel: bottom-left right after the HUD
   int eqh = m_eq_minimized ? 30 : EQ_PANEL_H;
   m_lay_eq_x = InpPanelX + 420 + InpEqGapX;
   m_lay_eq_y = m_lay_bot - eqh;
   if(m_lay_eq_y < 0) m_lay_eq_y = 0;

   //--- profit analyser: right column, three tiers
   int pw = PA_PANEL_W;
   int px = cw - pw;
   m_lay_eq_w = EQ_PANEL_W;
   int eq_right = m_lay_eq_x + m_lay_eq_w;
   int pa_h = m_lay_bot - InpPaPanelY;

   int narrow = cw - InpPaRightInset - eq_right - LAYOUT_GAP;
   if(narrow < 350 && (cw - InpPaRightInset - m_lay_eq_x - LAYOUT_GAP - EQ_NARROW_W) >= 400)
    {
      m_lay_eq_w = EQ_NARROW_W;
      eq_right   = m_lay_eq_x + m_lay_eq_w;
      narrow     = cw - InpPaRightInset - eq_right - LAYOUT_GAP;
    }
   if(narrow >= PA_PANEL_W)
     {
      pw = PA_PANEL_W;
      px = cw - InpPaRightInset - pw;
     }
   else if(narrow >= 290)
     {
      pw = narrow;
      px = cw - InpPaRightInset - pw;
     }
   else
     {
      px = m_lay_eq_x;
      pw = cw - InpPaRightInset - px;
      if(pw > 900) pw = 900;
      if(pw < 300) pw = 300;
      pa_h = m_lay_eq_y - 10 - InpPaPanelY;
     }
   if(pw < 280)
     {
      px = m_lay_eq_x;
      pw = cw - px;
      if(pw > 900) pw = 900;
      if(pw < 300) pw = 300;
      pa_h = m_lay_eq_y - 10 - InpPaPanelY;
     }
   m_lay_pa_x = px;
   m_lay_pa_w = pw;
   m_lay_pa_h = pa_h;
   if(m_lay_pa_h > m_lay_bot - InpPaPanelY)
      m_lay_pa_h = m_lay_bot - InpPaPanelY;
   if(m_lay_pa_h < PA_HEAD_H + PA_FOOT_H + 48)
      m_lay_pa_h = PA_HEAD_H + PA_FOOT_H + 48;

   int rows_area = m_lay_pa_h - PA_HEAD_H - PA_FOOT_H;
   int rows = rows_area / 24;
   if(rows < 3)  rows = 3;
   if(rows > 30) rows = 30;
   m_lay_pa_rows  = rows;
   m_lay_pa_pitch = (double)rows_area / (double)rows;
  }

//--- recompute the layout whenever the chart area really changed
void LayoutEnsure()
  {
   int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(cw <= 0) cw = 1280;
   if(ch <= 0) ch = 760;
   if(m_lay_bot <= 0 || cw != m_lay_cw || ch != m_lay_ch || PriceScaleWidth() != m_lay_scale)
      LayoutRecalc();
  }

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
//| Pure MQL4 ARGB Pixel Rasterizer Helpers (In-Panel Bitmap Canvas) |
//+------------------------------------------------------------------+
uint EqMakeARGB(uchar a, uchar r, uchar g, uchar b)
  {
   return (((uint)a << 24) | ((uint)r << 16) | ((uint)g << 8) | (uint)b);
  }

void EqClearCanvas(uint argb)
  {
   int total = ArraySize(m_eq_pixels);
   for(int p = 0; p < total; p++)
      m_eq_pixels[p] = argb;
  }

void EqPutPixel(int px, int py, uint argb)
  {
   if(px < 0 || px >= EQ_BMP_W || py < 0 || py >= EQ_BMP_H)
      return;
   m_eq_pixels[py * EQ_BMP_W + px] = argb;
  }

void EqBlendPixel(int px, int py, uchar r, uchar g, uchar b, uchar alpha)
  {
   if(px < 0 || px >= EQ_BMP_W || py < 0 || py >= EQ_BMP_H)
      return;
   int idx = py * EQ_BMP_W + px;
   uint dst = m_eq_pixels[idx];
   uint dr  = (dst >> 16) & 0xFF;
   uint dg  = (dst >> 8)  & 0xFF;
   uint db  =  dst        & 0xFF;
   uint a   = (uint)alpha;
   uint inv = 255 - a;
   uchar nr = (uchar)(((uint)r * a + dr * inv) / 255);
   uchar ng = (uchar)(((uint)g * a + dg * inv) / 255);
   uchar nb = (uchar)(((uint)b * a + db * inv) / 255);
   m_eq_pixels[idx] = EqMakeARGB(255, nr, ng, nb);
  }

void EqFillRect(int rx, int ry, int rw, int rh, uint argb)
  {
   for(int yy = ry; yy < ry + rh; yy++)
     {
      if(yy < 0 || yy >= EQ_BMP_H) continue;
      int row_off = yy * EQ_BMP_W;
      for(int xx = rx; xx < rx + rw; xx++)
        {
         if(xx < 0 || xx >= EQ_BMP_W) continue;
         m_eq_pixels[row_off + xx] = argb;
        }
     }
  }

void EqDrawRectOutline(int rx, int ry, int rw, int rh, uint argb)
  {
   for(int xx = rx; xx < rx + rw; xx++)
     {
      EqPutPixel(xx, ry, argb);
      EqPutPixel(xx, ry + rh - 1, argb);
     }
   for(int yy = ry; yy < ry + rh; yy++)
     {
      EqPutPixel(rx, yy, argb);
      EqPutPixel(rx + rw - 1, yy, argb);
     }
  }

void EqDrawHLineDashed(int x1, int x2, int py, uint argb, int dash, int gap)
  {
   int step = MathMax(1, dash + gap);
   for(int xx = x1; xx <= x2; xx += step)
     {
      int end_x = (int)MathMin((double)(xx + dash - 1), (double)x2);
      for(int dx = xx; dx <= end_x; dx++)
         EqPutPixel(dx, py, argb);
     }
  }

void EqDrawVLineDashed(int px, int y1, int y2, uint argb, int dash, int gap)
  {
   int step = MathMax(1, dash + gap);
   for(int yy = y1; yy <= y2; yy += step)
     {
      int end_y = (int)MathMin((double)(yy + dash - 1), (double)y2);
      for(int dy = yy; dy <= end_y; dy++)
         EqPutPixel(px, dy, argb);
     }
  }

void EqDrawLine(int x0, int y0, int x1, int y1, uint argb, int thickness)
  {
   int dx  = MathAbs(x1 - x0);
   int dy  = -MathAbs(y1 - y0);
   int sx  = (x0 < x1) ? 1 : -1;
   int sy  = (y0 < y1) ? 1 : -1;
   int err = dx + dy;

   while(true)
     {
      EqPutPixel(x0, y0, argb);
      if(thickness >= 2)
        {
         EqPutPixel(x0, y0 + 1, argb);
         EqPutPixel(x0 + 1, y0, argb);
        }
      if(x0 == x1 && y0 == y1)
         break;
      int e2 = 2 * err;
      if(e2 >= dy) { err += dy; x0 += sx; }
      if(e2 <= dx) { err += dx; y0 += sy; }
     }
  }

int EqValToY(double val, double v_min, double v_max, int plot_y, int plot_h)
  {
   double denom = MathMax(1e-6, v_max - v_min);
   double frac  = (val - v_min) / denom;
   if(frac < 0.0) frac = 0.0;
   if(frac > 1.0) frac = 1.0;
   return (plot_y + plot_h - (int)MathRound(frac * (double)plot_h));
  }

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

//+------------------------------------------------------------------+
//|  ARCTIC MINIMAL UI MODULE (inlined) - Mockup #10 exact rebuild   |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                          GoldX9_Arctic_UI.mqh    |
//|  GOLD X9 - ARCTIC MINIMAL UI (Mockup #10 exact rebuild)          |
//|  Full-width layout: header bar + 4 KPI cards + risk strip +      |
//|  hero equity curve + profit analyser + 3x3 strategy tiles +      |
//|  button bar + STOP TRADING switch (settings block).              |
//+------------------------------------------------------------------+

#define A_PX  "GX9A_"

//--- core globals required by the EA core
bool   g_trading_stopped   = false;
bool   g_arctic_wiped      = false;
int    g_arctic_cell_h     = 56;

//--- ui state
int    m_ax_tf_sel         = 9;      // equity window: 0..9 -> M1..ALL (default ALL)
int    m_ax_eq_w           = 0;
int    m_ax_eq_h           = 0;

//--- ARCTIC MINIMAL THEME
#define A_BG      C'18,22,31'
#define A_PANEL   C'22,28,40'
#define A_CARD    C'26,34,49'
#define A_CARD2   C'30,39,56'
#define A_BORDER  C'43,56,82'
#define A_BORDER_D C'34,44,66'
#define A_TRACK   C'35,45,66'
#define A_ICE     C'127,178,217'
#define A_ICE_B   C'168,212,240'
#define A_WHITE   C'237,243,250'
#define A_TEXT    C'199,211,227'
#define A_LABEL   C'126,140,163'
#define A_GREEN   C'31,220,164'
#define A_RED     C'255,59,92'
#define A_AMBER   C'255,184,48'
#define A_BLUE    C'95,140,205'
#define A_SHADOW  C'10,13,19'
#define A_DARKTXT C'18,24,34'

//--- forward declarations (must match the EA core prototypes exactly)
void Arctic_Init();
void Arctic_RenderAll();
void Arctic_RenderCountdown();
bool Arctic_HandleEvent(const int id,const long &lparam,const double &dparam,const string &sparam);
void Arctic_CleanAllObjects();

//+------------------------------------------------------------------+
//| PRIMITIVES                                                         |
//+------------------------------------------------------------------+
void A_Rect(string name,int x,int y,int w,int h,color bg,color bd)
  {
   if(w<1) w=1;
   if(h<1) h=1;
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_RECTANGLE_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_BACK,false);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,name,OBJPROP_COLOR,bd);
   ObjectSetInteger(0,name,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,name,OBJPROP_WIDTH,1);
  }

void A_Del(string name) { ObjectDelete(0,name); }

void A_Dot(string name,int x,int y,int d,color clr)
  { A_Rect(name,x,y,d,d,clr,clr); }

void A_Txt(string name,string text,int x,int y,color clr,int fs,bool bold,string font)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_BACK,false);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }
   string f=font;
   if(bold && StringFind(font,"Bold")<0) f=font+" Bold";
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetString(0,name,OBJPROP_TEXT,text);
   ObjectSetString(0,name,OBJPROP_FONT,f);
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,fs);
   ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
  }

void A_TxtR(string name,string text,int x,int y,color clr,int fs,bool bold,string font)
  {
   A_Txt(name,text,x,y,clr,fs,bold,font);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_RIGHT_UPPER);
  }

void A_TxtC(string name,string text,int x,int y,color clr,int fs,bool bold,string font)
  {
   A_Txt(name,text,x,y,clr,fs,bold,font);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_UPPER);
  }

void A_Btn(string name,string text,int x,int y,int w,int h,color bg,color fg,color bd,int fs)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_BUTTON,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_BACK,false);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,name,OBJPROP_COLOR,fg);
   ObjectSetInteger(0,name,OBJPROP_STATE,false);
   ObjectSetString(0,name,OBJPROP_TEXT,text);
   ObjectSetString(0,name,OBJPROP_FONT,"Segoe UI Bold");
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,fs);
  }

//+------------------------------------------------------------------+
//| ICONS - sized bitmaps (MQL4\Images\GoldX9Arctic) + vector fallback|
//+------------------------------------------------------------------+
void A_IcoVector(string kind,string key,int x,int y,int s,color clr);
void A_IcoWallet(string k,int x,int y,int s,color c);
void A_IcoChart(string k,int x,int y,int s,color c);
void A_IcoArrows(string k,int x,int y,int s,color c);
void A_IcoCalendar(string k,int x,int y,int s,color c);
void A_IcoShield(string k,int x,int y,int s,color c);
void A_IcoGear(string k,int x,int y,int s,color c);
void A_IcoPower(string k,int x,int y,int s,color c);
void A_IcoClock(string k,int x,int y,int s,color c);

void A_IcoWallet(string k,int x,int y,int s,color c)
  {
   int u=MathMax(1,s/10);
   A_Rect(A_PX+k+"a",x+u,y+3*u,8*u,6*u,c,c);
   A_Rect(A_PX+k+"b",x+u,y+3*u,8*u,1*u,A_CARD,A_CARD);
   A_Rect(A_PX+k+"c",x+5*u,y+5*u,3*u,2*u,A_CARD,c);
   A_Rect(A_PX+k+"d",x+6*u,y+5*u,1*u,2*u,c,c);
  }

void A_IcoChart(string k,int x,int y,int s,color c)
  {
   int u=MathMax(1,s/10);
   A_Rect(A_PX+k+"a",x+u,y+u,1*u,8*u,A_BORDER_D,A_BORDER_D);
   A_Rect(A_PX+k+"b",x+u,y+7*u,8*u,1*u,A_BORDER_D,A_BORDER_D);
   A_Rect(A_PX+k+"c",x+2*u,y+5*u,1*u,2*u,c,c);
   A_Rect(A_PX+k+"d",x+4*u,y+3*u,1*u,4*u,c,c);
   A_Rect(A_PX+k+"e",x+6*u,y+1*u,1*u,6*u,c,c);
  }

void A_IcoArrows(string k,int x,int y,int s,color c)
  {
   int u=MathMax(1,s/10);
   A_Rect(A_PX+k+"a",x+1*u,y+2*u,2*u,6*u,c,c);
   A_Rect(A_PX+k+"b",x+0*u,y+3*u,4*u,1*u,c,c);
   A_Rect(A_PX+k+"c",x+6*u,y+2*u,2*u,6*u,c,c);
   A_Rect(A_PX+k+"d",x+5*u,y+6*u,4*u,1*u,c,c);
  }

void A_IcoCalendar(string k,int x,int y,int s,color c)
  {
   int u=MathMax(1,s/10);
   A_Rect(A_PX+k+"a",x+u,y+2*u,8*u,7*u,A_CARD,c);
   A_Rect(A_PX+k+"b",x+u,y+2*u,8*u,2*u,c,c);
   A_Dot(A_PX+k+"c",x+2*u,y+5*u,u,c);
   A_Dot(A_PX+k+"d",x+4*u,y+5*u,u,c);
   A_Dot(A_PX+k+"e",x+6*u,y+5*u,u,c);
   A_Dot(A_PX+k+"f",x+2*u,y+7*u,u,c);
  }

void A_IcoShield(string k,int x,int y,int s,color c)
  {
   int u=MathMax(1,s/10);
   A_Rect(A_PX+k+"a",x+2*u,y+u,6*u,2*u,c,c);
   A_Rect(A_PX+k+"b",x+2*u,y+3*u,6*u,3*u,c,c);
   A_Rect(A_PX+k+"c",x+3*u,y+6*u,4*u,2*u,c,c);
   A_Rect(A_PX+k+"d",x+4*u,y+8*u,2*u,1*u,c,c);
   A_Rect(A_PX+k+"e",x+3*u,y+4*u,1*u,1*u,A_CARD,A_CARD);
   A_Rect(A_PX+k+"f",x+4*u,y+5*u,1*u,1*u,A_CARD,A_CARD);
   A_Rect(A_PX+k+"g",x+5*u,y+4*u,2*u,1*u,A_CARD,A_CARD);
  }

void A_IcoGear(string k,int x,int y,int s,color c)
  {
   int u=MathMax(1,s/10);
   A_Rect(A_PX+k+"a",x+3*u,y+3*u,4*u,4*u,c,c);
   A_Rect(A_PX+k+"b",x+4*u,y+u,2*u,2*u,c,c);
   A_Rect(A_PX+k+"c",x+4*u,y+7*u,2*u,2*u,c,c);
   A_Rect(A_PX+k+"d",x+u,y+4*u,2*u,2*u,c,c);
   A_Rect(A_PX+k+"e",x+7*u,y+4*u,2*u,2*u,c,c);
   A_Rect(A_PX+k+"f",x+4*u,y+4*u,2*u,2*u,A_CARD,A_CARD);
  }

void A_IcoPower(string k,int x,int y,int s,color c)
  {
   int u=MathMax(1,s/10);
   A_Rect(A_PX+k+"a",x+3*u,y+u,2*u,3*u,c,c);
   A_Rect(A_PX+k+"b",x+u,y+3*u,1*u,3*u,c,c);
   A_Rect(A_PX+k+"c",x+8*u,y+3*u,1*u,3*u,c,c);
   A_Rect(A_PX+k+"d",x+u,y+6*u,3*u,1*u,c,c);
   A_Rect(A_PX+k+"e",x+6*u,y+6*u,3*u,1*u,c,c);
   A_Rect(A_PX+k+"f",x+2*u,y+8*u,2*u,1*u,c,c);
   A_Rect(A_PX+k+"g",x+6*u,y+8*u,2*u,1*u,c,c);
  }

void A_IcoClock(string k,int x,int y,int s,color c)
  {
   int u=MathMax(1,s/10);
   A_Rect(A_PX+k+"a",x+2*u,y+u,6*u,1*u,c,c);
   A_Rect(A_PX+k+"b",x+2*u,y+8*u,6*u,1*u,c,c);
   A_Rect(A_PX+k+"c",x+u,y+2*u,1*u,6*u,c,c);
   A_Rect(A_PX+k+"d",x+8*u,y+2*u,1*u,6*u,c,c);
   A_Rect(A_PX+k+"e",x+4*u,y+3*u,1*u,3*u,c,c);
   A_Rect(A_PX+k+"f",x+5*u,y+5*u,2*u,1*u,c,c);
  }

void A_IcoVector(string kind,string key,int x,int y,int s,color clr)
  {
   if(kind=="wallet")        A_IcoWallet(key,x,y,s,clr);
   else if(kind=="chart")    A_IcoChart(key,x,y,s,clr);
   else if(kind=="arrows")   A_IcoArrows(key,x,y,s,clr);
   else if(kind=="calendar") A_IcoCalendar(key,x,y,s,clr);
   else if(kind=="shield")   A_IcoShield(key,x,y,s,clr);
   else if(kind=="gear")     A_IcoGear(key,x,y,s,clr);
   else if(kind=="power")    A_IcoPower(key,x,y,s,clr);
   else if(kind=="clock")    A_IcoClock(key,x,y,s,clr);
   else if(kind=="logo")
     {
      A_IcoShield(key,x,y,s,clr);
      A_Dot(A_PX+key+"z",x+s/2-1,y+s/2-1,2,A_AMBER);
     }
  }

void A_IcoBmp(string key,string file,int x,int y,int s)
  {
   string nm=A_PX+"ico_"+key;
   //--- only size-matched assets are ever loaded (a 96px source scaled by MT4
   //   turns into mud at 16px) - if absent the vector glyph below stays visible.
   string sz=(s<=16)?"_16":"_20";
   string rel="GoldX9Arctic\\icon_"+file+sz+".bmp";
   string abs=TerminalInfoString(TERMINAL_DATA_PATH)+"\\MQL4\\Images\\"+rel;
   if(!FileIsExist(abs))
     {
      ObjectDelete(0,nm);
      return;
     }
   if(ObjectFind(0,nm)<0)
     {
      ObjectCreate(0,nm,OBJ_BITMAP_LABEL,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_BACK,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,nm,OBJPROP_XSIZE,s);
   ObjectSetInteger(0,nm,OBJPROP_YSIZE,s);
   ObjectSetString(0,nm,OBJPROP_BMPFILE,0,rel);
   ObjectSetString(0,nm,OBJPROP_BMPFILE,1,rel);
  }

void A_Icon(string kind,string key,int x,int y,int s,color clr)
  {
   //--- vector glyph is always drawn (guaranteed visible, crisp at any size);
   //   a proven size-matched bitmap is layered on top when available.
   A_IcoVector(kind,key,x,y,s,clr);
   if(InpUseImageSkin)
      A_IcoBmp(key,kind,x,y,s);
  }

//+------------------------------------------------------------------+
//| HEADER BAR (mockup #10): logo + LIVE | clock | TF chip + MAGIC   |
//+------------------------------------------------------------------+
void Ax_Header(int x,int y,int w)
  {
   bool halted=(m_daily_halted||m_total_halted);
   A_Rect(A_PX+"hBg",x,y,w,56,A_PANEL,A_BORDER);
   A_Rect(A_PX+"hAcc",x,y,w,2,A_ICE,A_ICE);

   A_Rect(A_PX+"hLogoBg",x+12,y+15,26,26,A_CARD,A_BORDER);
   A_Icon("logo","hdr",x+15,y+18,20,A_ICE_B);
   A_Txt(A_PX+"hTitle","GOLD X9",x+48,y+19,A_WHITE,13,true,"Segoe UI");

   color stc=halted?A_RED:(g_trading_stopped?A_RED:(m_user_paused?A_AMBER:A_GREEN));
   string stt=halted?"HALTED":(g_trading_stopped?"STOPPED":(m_user_paused?"PAUSED":"LIVE"));
   A_Rect(A_PX+"hLiveBg",x+132,y+17,74,22,C'16,32,27',stc);
   A_Dot(A_PX+"hDot",x+141,y+25,6,stc);
   A_Txt(A_PX+"hStat",stt,x+152,y+20,stc,9,true,"Segoe UI");

   int cx=x+w/2;
   A_Icon("clock","hdr2",cx-52,y+20,16,A_LABEL);
   A_Txt(A_PX+"hTime",TimeToString(TimeCurrent(),TIME_SECONDS),cx-30,y+17,A_WHITE,15,true,"Consolas");

   A_Rect(A_PX+"hMagBg",x+w-186,y+16,104,24,C'35,45,66',A_BORDER);
   A_TxtC(A_PX+"hMag","MAGIC "+IntegerToString(InpMagicNumber),x+w-134,y+21,A_WHITE,9,true,"Consolas");
   A_Rect(A_PX+"hCdBg",x+w-74,y+16,62,24,A_CARD,A_BORDER);
   A_TxtC(A_PX+"hCd",X9PeriodLabel()+" --:--",x+w-43,y+21,A_ICE_B,9,true,"Consolas");
  }

//+------------------------------------------------------------------+
//| KPI ROW (mockup #10): 4 clean cards, label + big value           |
//+------------------------------------------------------------------+
void Ax_KpiCard(string key,int x,int y,int w,int h,string lbl,string val,color vclr)
  {
   A_Rect(A_PX+"k_"+key,x,y,w,h,A_CARD,A_BORDER);
   A_Txt(A_PX+"kl_"+key,lbl,x+14,y+12,A_LABEL,8,true,"Segoe UI");
   A_Txt(A_PX+"kv_"+key,val,x+14,y+30,vclr,19,true,"Consolas");
  }

void Ax_KpiRow(int x,int y,int w,int h)
  {
   double balance=AccountBalance();
   double equity=AccountEquity();
   double floating=equity-balance;
   double today=0.0; int tw=0,tl=0;
   GetTodayStats(today,tw,tl);

   color fclr=(floating>0.001)?A_GREEN:(floating<-0.001?A_RED:A_WHITE);
   color tclr=(today>0.001)?A_GREEN:(today<-0.001?A_RED:A_WHITE);

   int gap=10;
   int cw=(w-3*gap)/4;
   Ax_KpiCard("bal",x,y,cw,h,"BALANCE","$"+DoubleToString(balance,2),A_WHITE);
   Ax_KpiCard("eq",x+cw+gap,y,cw,h,"EQUITY","$"+DoubleToString(equity,2),A_WHITE);
   Ax_KpiCard("flt",x+2*(cw+gap),y,cw,h,"FLOATING",
              (floating>=0.0?"+$":"-$")+DoubleToString(MathAbs(floating),2),fclr);
   Ax_KpiCard("tdy",x+3*(cw+gap),y,cw,h,"TODAY",
              (today>=0.0?"+$":"-$")+DoubleToString(MathAbs(today),2),tclr);
  }

//+------------------------------------------------------------------+
//| RISK STRIP (mockup #10): DAILY DD | MAX DD, thin ice bars        |
//+------------------------------------------------------------------+
void Ax_RiskStrip(int x,int y,int w)
  {
   double equity=AccountEquity();
   double ref_peak=MathMax(m_peak_equity,MathMax(AccountBalance(),equity));
   double dd_d=(m_initial_daily_equity>0.0)?MathMax(0.0,((m_initial_daily_equity-equity)/m_initial_daily_equity)*100.0):0.0;
   double dd_t=(ref_peak>0.0)?MathMax(0.0,((ref_peak-equity)/ref_peak)*100.0):0.0;

   int half=w/2-12;
   int bx1=x, bx2=x+w/2+12;

   A_Txt(A_PX+"rDl","DAILY DD",bx1,y,A_LABEL,8,true,"Segoe UI");
   A_TxtR(A_PX+"rDv",StringFormat("%.2f%% / %.2f%%",dd_d,InpMaxDailyDDPercent),bx1+half,y,A_TEXT,8,true,"Consolas");
   A_Rect(A_PX+"rDt",bx1,y+15,half,4,A_TRACK,A_TRACK);
   double rd=(InpMaxDailyDDPercent>0.0)?MathMin(1.0,dd_d/InpMaxDailyDDPercent):0.0;
   color dc=(rd>=0.75)?A_RED:(rd>=0.45?A_AMBER:A_ICE);
   int fw=(int)MathRound((half-2)*rd);
   if(fw>0) A_Rect(A_PX+"rDf",bx1+1,y+16,MathMax(1,fw),2,dc,dc);
   else     A_Del(A_PX+"rDf");

   A_Txt(A_PX+"rTl","MAX DD",bx2,y,A_LABEL,8,true,"Segoe UI");
   A_TxtR(A_PX+"rTv",StringFormat("%.2f%% / %.2f%%",dd_t,InpMaxTotalDDPercent),bx2+half,y,A_TEXT,8,true,"Consolas");
   A_Rect(A_PX+"rTt",bx2,y+15,half,4,A_TRACK,A_TRACK);
   double rt=(InpMaxTotalDDPercent>0.0)?MathMin(1.0,dd_t/InpMaxTotalDDPercent):0.0;
   color tc=(rt>=0.75)?A_RED:(rt>=0.45?A_AMBER:A_ICE);
   int tw2=(int)MathRound((half-2)*rt);
   if(tw2>0) A_Rect(A_PX+"rTf",bx2+1,y+16,MathMax(1,tw2),2,tc,tc);
   else     A_Del(A_PX+"rTf");
  }

//+------------------------------------------------------------------+
//| BUTTON BAR (mockup #10): 10 buttons single row                   |
//+------------------------------------------------------------------+
void Ax_Buttons(int x,int y,int w,int h)
  {
   bool halted=(m_daily_halted||m_total_halted);
   string labels[10]={"PAUSE","LEVELS","CLOSE BUY","CLOSE SELL","DEL PEND","CLOSE ALL","BE ALL","TRAIL","SAVE","REFRESH"};
   string names[10]={"bPause","bLvls","bCBuy","bCSell","bDel","bCAll","bBE","bTrail","bSave","bRef"};
   if(m_user_paused) labels[0]="RESUME";
   if(halted)        { labels[0]="RESET HALT"; names[0]="bReset"; }

   int gap=8;
   int bw=(w-9*gap)/10;
   for(int i=0;i<10;i++)
     {
      int bx=x+i*(bw+gap);
      color bg=A_CARD, fg=A_TEXT, bd=A_BORDER;
      if(i==0 && !halted)       { bg=m_user_paused?C'52,40,14':A_ICE; fg=m_user_paused?A_AMBER:A_DARKTXT; bd=m_user_paused?A_AMBER:A_ICE; }
      if(i==0 && halted)        { bg=C'44,16,22'; fg=A_RED; bd=A_RED; }
      if(i==1 && m_show_swing_lines) { bg=C'18,38,52'; fg=A_ICE_B; bd=A_ICE; }
      if(i==3)                  { fg=A_RED; bd=C'70,30,40'; }
      if(i==2)                  { fg=A_GREEN; bd=C'24,52,44'; }
      if(i==5)                  { fg=A_WHITE; bd=C'70,30,40'; }
      A_Btn(A_PX+names[i],labels[i],bx,y,bw,h,bg,fg,bd,8);
     }
  }

//+------------------------------------------------------------------+
//| STRATEGY TILES (mockup #10 style): name + BUY/SELL/PEND/WAIT +   |
//| ENTRY / SL / TP row. 9 strategies -> 3x3 grid.                   |
//+------------------------------------------------------------------+
void Ax_Tile(string key,int x,int y,int w,int h,int idx)
  {
   string names[9]={"D1 HEAVY","D1 MID","D1 FAST","H4 BREAK","H1 WIDE","H1 MID","H1 TIGHT","H1 SCALP","M15 BASE"};
   bool active=m_strategies[idx].active;

   CollectStrategyOrders(idx);
   bool has_buy=false,has_sell=false,has_pend=false;
   for(int o=0;o<g_ord_n;o++)
     {
      if(g_ord_market[o] && g_ord_side[o]=="BUY")  has_buy=true;
      if(g_ord_market[o] && g_ord_side[o]=="SELL") has_sell=true;
      if(!g_ord_market[o])                          has_pend=true;
     }
   bool open=(has_buy||has_sell);

   A_Rect(A_PX+"t_"+key,x,y,w,h,open?A_CARD:A_PANEL,A_BORDER);
   if(open)
     {
      color pc=(g_ord_pl[0]>0.001)?A_GREEN:(g_ord_pl[0]<-0.001?A_RED:A_ICE);
      A_Rect(A_PX+"tb_"+key,x,y,2,h,pc,pc);
     }
   else A_Del(A_PX+"tb_"+key);

   A_Txt(A_PX+"tn_"+key,names[idx],x+10,y+8,A_WHITE,8,true,"Segoe UI");
   string tag=TFToString(m_strategies[idx].tf);
   if(!active) tag="OFF";
   A_TxtR(A_PX+"tt_"+key,tag,x+w-8,y+8,active?A_LABEL:A_RED,7,true,"Consolas");

   //--- status chips BUY / SELL / PEND / WAIT
   int cw2=(w-20-3*6)/4;
   int cyy=y+24;
   bool lit[4];
   lit[0]=has_buy; lit[1]=has_sell; lit[2]=has_pend; lit[3]=active&&!open&&!has_pend;
   color fillc[4]; color txtc[4];
   fillc[0]=C'16,58,44';  txtc[0]=A_GREEN;
   fillc[1]=C'58,18,26';  txtc[1]=A_RED;
   fillc[2]=C'18,34,58';  txtc[2]=A_BLUE;
   fillc[3]=C'52,40,14';  txtc[3]=A_AMBER;
   string chipt[4]={"BUY","SELL","PEND","WAIT"};
   for(int c=0;c<4;c++)
     {
      int cx2=x+10+c*(cw2+6);
      color bgc=lit[c]?fillc[c]:A_CARD;
      color bdc=lit[c]?txtc[c]:A_BORDER_D;
      color txc=lit[c]?txtc[c]:C'70,82,100';
      A_Rect(A_PX+"tc_"+key+IntegerToString(c),cx2,cyy,cw2,14,bgc,bdc);
      A_TxtC(A_PX+"tct_"+key+IntegerToString(c),chipt[c],cx2+cw2/2,cyy+2,txc,6,true,"Segoe UI");
     }

   //--- ENTRY / SL / TP row
   string ev="--", sv="--", tv="--";
   if(g_ord_n>0)
     {
      ev=TilePx(g_ord_entry[0]);
      sv=(g_ord_market[0]&&g_ord_trail[0])?"TSL "+TilePx(g_ord_sl[0]):TilePx(g_ord_sl[0]);
      tv=TilePx(g_ord_tp[0]);
     }
   int ey=y+h-18;
   A_Txt(A_PX+"te1_"+key,"ENTRY",x+10,ey,A_LABEL,6,true,"Segoe UI");
   A_Txt(A_PX+"te2_"+key,ev,x+42,ey,A_TEXT,7,true,"Consolas");
   A_Txt(A_PX+"ts1_"+key,"SL",x+w/2-8,ey,A_LABEL,6,true,"Segoe UI");
   A_Txt(A_PX+"ts2_"+key,sv,x+w/2+8,ey,A_TEXT,7,true,"Consolas");
   A_Txt(A_PX+"tt1_"+key,"TP",x+w-64,ey,A_LABEL,6,true,"Segoe UI");
   A_Txt(A_PX+"tt2_"+key,tv,x+w-48,ey,A_TEXT,7,true,"Consolas");
  }

void Ax_Tiles(int x,int y,int w,int h)
  {
   int gap=10;
   int cw=(w-2*gap)/3;
   int ch=(h-2*gap)/3;
   for(int i=0;i<9;i++)
     {
      int r=i/3, c=i%3;
      Ax_Tile(IntegerToString(i),x+c*(cw+gap),y+r*(ch+gap),cw,ch,i);
     }
  }

//+------------------------------------------------------------------+
//| SETTINGS BLOCK (mockup #10): 3 sliders + STOP TRADING switch     |
//+------------------------------------------------------------------+
void Ax_Slider(string key,int x,int y,int w,string lbl,string val,double pct)
  {
   A_Txt(A_PX+"sl_"+key,lbl,x,y+2,A_LABEL,7,true,"Consolas");
   int tx=x+30, tw=w-30-52;
   A_Rect(A_PX+"st_"+key,tx,y+6,tw,3,A_TRACK,A_TRACK);
   double p=MathMin(1.0,MathMax(0.0,pct));
   int hx=tx+(int)MathRound((tw-8)*p);
   A_Rect(A_PX+"sh_"+key,hx,y+2,8,10,A_ICE_B,A_ICE_B);
   A_TxtR(A_PX+"sv_"+key,val,x+w,y+2,A_TEXT,7,true,"Consolas");
  }

void Ax_Settings(int x,int y,int w,int h)
  {
   A_Rect(A_PX+"setBg",x,y,w,h,A_PANEL,A_BORDER);
   Ax_Slider("dd",x+12,y+6,w-24,"DD",StringFormat("%.0f%%",InpMaxDailyDDPercent),InpMaxDailyDDPercent/25.0);
   Ax_Slider("hw",x+12,y+22,w-24,"HWM",StringFormat("%.0f%%",InpMaxTotalDDPercent),InpMaxTotalDDPercent/100.0);
   Ax_Slider("lt",x+12,y+38,w-24,"LOT",
             (InpLotSizingMethod==0)?DoubleToString(InpFixedLotSize,2):"AUTO",
             (InpLotSizingMethod==0)?MathMin(1.0,InpFixedLotSize/0.5):0.5);

   int ty=y+h-30;
   bool stopped=g_trading_stopped;
   A_Rect(A_PX+"bStop",x+12,ty,46,22,stopped?A_RED:C'58,18,26',A_RED);
   A_Rect(A_PX+"bStopK",stopped?x+42:x+14,ty+3,16,16,A_WHITE,A_WHITE);
   A_Txt(A_PX+"bStopT",stopped?"TRADING STOPPED":"STOP TRADING",x+68,ty+5,A_RED,9,true,"Segoe UI");
  }


//+------------------------------------------------------------------+
//| PROFIT ANALYSER (mockup #10): stats + PER-STRATEGY + DAILY P/L   |
//+------------------------------------------------------------------+
void Ax_Analyser(int x,int y,int w,int h)
  {
   A_Rect(A_PX+"paBg",x,y,w,h,A_PANEL,A_BORDER);
   A_Txt(A_PX+"paH","PROFIT ANALYSER",x+12,y+12,A_WHITE,10,true,"Segoe UI");

   //--- direct history scan (always in sync with the account history)
   int sc_n=0;
   int    sc_magic[600];
   double sc_net[600];
   datetime sc_ct[600];
   ArrayInitialize(sc_magic,0);
   ArrayInitialize(sc_net,0.0);
   ArrayInitialize(sc_ct,0);
   int total=OrdersHistoryTotal();
   for(int i=total-1;i>=0 && sc_n<600;i--)
     {
      if(!OrderSelect(i,SELECT_BY_POS,MODE_HISTORY)) continue;
      if(OrderSymbol()!=Symbol()) continue;
      if(OrderType()>OP_SELL) continue;
      int mgv=OrderMagicNumber();
      if(mgv<InpMagicNumber+1||mgv>InpMagicNumber+9) continue;
      sc_magic[sc_n]=mgv;
      sc_net[sc_n]=OrderProfit()+OrderSwap()+OrderCommission();
      sc_ct[sc_n]=OrderCloseTime();
      sc_n++;
     }

   double gp=0.0,gls=0.0,net=0.0;
   int wins=0,losses=0;
   for(int s2=0;s2<sc_n;s2++)
     {
      net+=sc_net[s2];
      if(sc_net[s2]>=0.0) { gp+=sc_net[s2]; wins++; }
      else { gls+=MathAbs(sc_net[s2]); losses++; }
     }
   int trd=wins+losses;
   double wr=(trd>0)?100.0*(double)wins/(double)trd:0.0;
   double pf=(gls>0.0000001)?(gp/gls):0.0;
   double exp=(trd>0)?(net/(double)trd):0.0;
   double maxdd=0.0,peak=0.0;
   for(int i3=0;i3<m_eq_count;i3++)
     {
      if(m_eq_points[i3].equity>peak) peak=m_eq_points[i3].equity;
      if(peak>0.0)
        {
         double dd=(peak-m_eq_points[i3].equity)/peak*100.0;
         if(dd>maxdd) maxdd=dd;
        }
     }

   //--- adaptive sizing: every block must fit at any window height
   int set_h=84;
   int content_top=y+32;
   int content_bot=y+h-set_h-6;
   int avail=content_bot-content_top;
   bool show_daily=true;
   int units=20;
   int rowh=avail/units;
   if(rowh<11 && avail/15>=11) { show_daily=false; units=15; rowh=avail/units; }
   if(rowh<11) rowh=11;
   if(rowh>19) rowh=19;
   int fs=(rowh>=16)?8:7;

   int ry=content_top;
   string sLbl[5]={"NET PROFIT","WIN RATE","PROFIT FACTOR","EXPECTANCY","MAX DD"};
   string sVal[5];
   sVal[0]=(net>=0.0?"+$":"-$")+DoubleToString(MathAbs(net),2);
   sVal[1]=StringFormat("%.2f%%",wr);
   sVal[2]=StringFormat("%.2f",pf);
   sVal[3]=(exp>=0.0?"+$":"-$")+DoubleToString(MathAbs(exp),2);
   sVal[4]=StringFormat("%.2f%%",maxdd);
   color sClr[5];
   sClr[0]=(net>0.001)?A_GREEN:(net<-0.001?A_RED:A_WHITE);
   sClr[1]=A_WHITE; sClr[2]=A_WHITE;
   sClr[3]=(exp>0.001)?A_GREEN:(exp<-0.001?A_RED:A_WHITE);
   sClr[4]=(maxdd>0.01)?A_RED:A_WHITE;
   for(int s=0;s<5;s++)
     {
      A_Txt(A_PX+"psl"+IntegerToString(s),sLbl[s],x+12,ry+s*rowh,A_LABEL,fs,true,"Segoe UI");
      A_TxtR(A_PX+"psv"+IntegerToString(s),sVal[s],x+w-12,ry+s*rowh,sClr[s],fs+1,true,"Consolas");
     }
   ry+=5*rowh;
   A_Rect(A_PX+"paD1",x+12,ry,w-24,1,A_BORDER_D,A_BORDER_D);
   ry+=4;
   A_Txt(A_PX+"paS1","PER-STRATEGY",x+12,ry,A_LABEL,7,true,"Segoe UI");
   ry+=14;

   datetime today0=iTime(Symbol(),PERIOD_D1,0);
   int col1=x+w*3/5, col2=x+w-12;
   for(int k=0;k<9;k++)
     {
      int mg=InpMagicNumber+1+k;
      double tot=0.0,tod=0.0;
      for(int t=0;t<sc_n;t++)
        {
         if(sc_magic[t]!=mg) continue;
         tot+=sc_net[t];
         if(sc_ct[t]>=today0) tod+=sc_net[t];
        }
      color c1=(tod>0.001)?A_GREEN:(tod<-0.001?A_RED:A_LABEL);
      color c2=(tot>0.001)?A_GREEN:(tot<-0.001?A_RED:A_LABEL);
      A_Txt(A_PX+"pss"+IntegerToString(k),"S"+IntegerToString(k+1),x+12,ry,A_LABEL,fs,true,"Consolas");
      A_TxtR(A_PX+"pst"+IntegerToString(k),(tod>=0.0?"+$":"-$")+DoubleToString(MathAbs(tod),2),col1,ry,c1,fs,true,"Consolas");
      A_TxtR(A_PX+"psu"+IntegerToString(k),(tot>=0.0?"+$":"-$")+DoubleToString(MathAbs(tot),2),col2,ry,c2,fs,true,"Consolas");
      ry+=rowh;
     }

   if(show_daily)
     {
      ry+=2;
      A_Rect(A_PX+"paD2",x+12,ry,w-24,1,A_BORDER_D,A_BORDER_D);
      ry+=4;
      A_Txt(A_PX+"paS2","DAILY P/L",x+12,ry,A_LABEL,7,true,"Segoe UI");
      ry+=14;

      int dayid[12]; double dgp[12]; double dgl[12]; double dnet[12]; int dn=0;
      ArrayInitialize(dayid,0);
      ArrayInitialize(dgp,0.0);
      ArrayInitialize(dgl,0.0);
      ArrayInitialize(dnet,0.0);
      for(int t2=0;t2<sc_n;t2++)
        {
         int id=TimeYear(sc_ct[t2])*10000+TimeMonth(sc_ct[t2])*100+TimeDay(sc_ct[t2]);
         int f=-1;
         for(int q=0;q<dn;q++) if(dayid[q]==id) { f=q; break; }
         if(f<0)
           {
            if(dn>=12) continue;
            f=dn; dayid[f]=id; dgp[f]=0.0; dgl[f]=0.0; dnet[f]=0.0; dn++;
           }
         if(sc_net[t2]>=0.0) dgp[f]+=sc_net[t2]; else dgl[f]+=sc_net[t2];
         dnet[f]+=sc_net[t2];
        }
      for(int a=0;a<dn-1;a++)
         for(int b2=a+1;b2<dn;b2++)
            if(dayid[b2]>dayid[a])
              {
               int ti=dayid[a]; dayid[a]=dayid[b2]; dayid[b2]=ti;
               double tg=dgp[a]; dgp[a]=dgp[b2]; dgp[b2]=tg;
               tg=dgl[a]; dgl[a]=dgl[b2]; dgl[b2]=tg;
               tg=dnet[a]; dnet[a]=dnet[b2]; dnet[b2]=tg;
              }
      int ca=x+12+(w-24)/3, cb=x+12+2*(w-24)/3, cc=x+w-12;
      for(int r=0;r<4;r++)
        {
         if(r<dn)
           {
            A_TxtR(A_PX+"pdg"+IntegerToString(r),"$"+DoubleToString(dgp[r],2),ca,ry,A_GREEN,fs,true,"Consolas");
            A_TxtR(A_PX+"pdl"+IntegerToString(r),"-$"+DoubleToString(MathAbs(dgl[r]),2),cb,ry,A_RED,fs,true,"Consolas");
            color nc2=(dnet[r]>0.001)?A_GREEN:(dnet[r]<-0.001?A_RED:A_LABEL);
            A_TxtR(A_PX+"pdn"+IntegerToString(r),(dnet[r]>=0.0?"+$":"-$")+DoubleToString(MathAbs(dnet[r]),2),cc,ry,nc2,fs,true,"Consolas");
           }
         else
           {
            A_TxtR(A_PX+"pdg"+IntegerToString(r),"--",ca,ry,C'60,72,90',fs,false,"Consolas");
            A_TxtR(A_PX+"pdl"+IntegerToString(r),"--",cb,ry,C'60,72,90',fs,false,"Consolas");
            A_TxtR(A_PX+"pdn"+IntegerToString(r),"--",cc,ry,C'60,72,90',fs,false,"Consolas");
           }
         ry+=rowh;
        }
     }

   Ax_Settings(x+10,y+h-set_h,w-20,set_h);
  }


//+------------------------------------------------------------------+
//| EQUITY CURVE (mockup #10): hero panel with raster gradient       |
//+------------------------------------------------------------------+
int AxWindowSeconds()
  {
   switch(m_ax_tf_sel)
     {
      case 0:  return 3600;
      case 1:  return 18000;
      case 2:  return 54000;
      case 3:  return 108000;
      case 4:  return 216000;
      case 5:  return 864000;
      case 6:  return 2592000;
      case 7:  return 12096000;
      default: return 0;
     }
  }

//--- stride-aware raster helpers (canvas = m_ax_eq_w x m_ax_eq_h) ---
void AxPx(int px,int py,uint argb)
  {
   if(px<0||px>=m_ax_eq_w||py<0||py>=m_ax_eq_h) return;
   m_eq_pixels[py*m_ax_eq_w+px]=argb;
  }

void AxBlend(int px,int py,int r,int g,int b,int alpha)
  {
   if(px<0||px>=m_ax_eq_w||py<0||py>=m_ax_eq_h) return;
   if(alpha<=0) return;
   if(alpha>255) alpha=255;
   int idx=py*m_ax_eq_w+px;
   uint dst=m_eq_pixels[idx];
   uint dr=(dst>>16)&0xFF;
   uint dg=(dst>>8)&0xFF;
   uint db=dst&0xFF;
   uint a=(uint)alpha, inv=255-a;
   uchar nr=(uchar)(((uint)r*a+dr*inv)/255);
   uchar ng=(uchar)(((uint)g*a+dg*inv)/255);
   uchar nb=(uchar)(((uint)b*a+db*inv)/255);
   m_eq_pixels[idx]=EqMakeARGB(255,nr,ng,nb);
  }

void AxClear(uint argb)
  {
   int total=ArraySize(m_eq_pixels);
   for(int p=0;p<total;p++) m_eq_pixels[p]=argb;
  }

void AxLine(int x0,int y0,int x1,int y1,uint argb,int thick)
  {
   int dx=MathAbs(x1-x0), dy=MathAbs(y1-y0);
   int sx=(x0<x1)?1:-1, sy=(y0<y1)?1:-1;
   int err=dx-dy;
   if(thick<1) thick=1;
   while(true)
     {
      for(int tx=0;tx<thick;tx++)
         for(int ty=0;ty<thick;ty++)
            AxPx(x0+tx,y0+ty,argb);
      if(x0==x1 && y0==y1) break;
      int e2=2*err;
      if(e2>-dy) { err-=dy; x0+=sx; }
      if(e2<dx)  { err+=dx; y0+=sy; }
     }
  }

void Ax_EqRaster(int x,int y,int w,int h)
  {
   if(w<40||h<30) return;
   //--- fixed 462x168 canvas: same buffer layout + same ResourceCreate call as the
   //   proven original raster; the bitmap is scaled up to the panel body.
   int CW=EQ_BMP_W, CH=EQ_BMP_H;
   m_ax_eq_w=CW; m_ax_eq_h=CH;
   if(ArraySize(m_eq_pixels)<CW*CH)
      ArrayResize(m_eq_pixels,CW*CH);

   uint bg_c=EqMakeARGB(255,24,30,42);
   uint bd_c=EqMakeARGB(255,43,56,82);
   uint grid_c=EqMakeARGB(255,32,42,62);
   uint line_c=EqMakeARGB(255,168,212,240);
   AxClear(bg_c);
   AxLine(0,0,CW-1,0,bd_c,1);
   AxLine(0,CH-1,CW-1,CH-1,bd_c,1);
   AxLine(0,0,0,CH-1,bd_c,1);
   AxLine(CW-1,0,CW-1,CH-1,bd_c,1);
   for(int g=1;g<=3;g++)
      AxLine(1,CH*g/4,CW-2,CH*g/4,grid_c,1);

   //--- slice equity series by time window
   int win=AxWindowSeconds();
   datetime cutoff=(win>0)?(TimeCurrent()-(datetime)win):0;
   double eqs[];
   int n=0;
   for(int i=0;i<m_eq_count;i++)
     {
      if(cutoff>0 && m_eq_points[i].time<cutoff) continue;
      ArrayResize(eqs,n+1);
      eqs[n]=m_eq_points[i].equity; n++;
     }
   if(n<2)
     {
      n=0;
      for(int i2=0;i2<m_eq_count;i2++)
        {
         ArrayResize(eqs,n+1);
         eqs[n]=m_eq_points[i2].equity; n++;
        }
     }

   int pad=6;
   int px0=pad, py0=pad, pw=CW-2*pad, ph=CH-2*pad;

   if(n<2)
     {
      int fy=py0+ph/2;
      AxLine(px0,fy,px0+pw,fy,EqMakeARGB(255,90,104,128),1);
     }
   else
     {
      double vmin=eqs[0], vmax=eqs[0];
      for(int k=1;k<n;k++)
        {
         if(eqs[k]<vmin) vmin=eqs[k];
         if(eqs[k]>vmax) vmax=eqs[k];
        }
      if(vmax-vmin<0.00001) { vmax=vmin+1.0; }
      double padv=(vmax-vmin)*0.12;
      vmin-=padv; vmax+=padv;

      int prevx=px0, prevy=EqValToY(eqs[0],vmin,vmax,py0,ph);
      int base=py0+ph;
      for(int s=1;s<n;s++)
        {
         int cx2=px0+(int)MathRound((double)pw*(double)s/(double)(n-1));
         int cy2=EqValToY(eqs[s],vmin,vmax,py0,ph);
         int xa=prevx, xb=cx2, ya=prevy, yb=cy2;
         if(xb<xa) { int tx=xa; xa=xb; xb=tx; int ty2=ya; ya=yb; yb=ty2; }
         if(xb==xa) xb=xa+1;
         for(int xx=xa;xx<=xb;xx++)
           {
            double t=(double)(xx-xa)/(double)(xb-xa);
            int yy=(int)MathRound((double)ya+((double)yb-(double)ya)*t);
            for(int yfill=yy;yfill<=base;yfill++)
              {
               double ft=(base-yy>0)?((double)(yfill-yy)/(double)(base-yy)):1.0;
               int alpha=(int)MathRound(70.0*(1.0-ft));
               if(alpha>0) AxBlend(xx,yfill,127,178,217,alpha);
              }
           }
         AxLine(prevx,prevy,cx2,cy2,line_c,2);
         prevx=cx2; prevy=cy2;
        }
     }

   if(ResourceCreate(m_eq_res_name,m_eq_pixels,(uint)CW,(uint)CH,0,0,(uint)CW,COLOR_FORMAT_ARGB_NORMALIZE))
     {
      string bmp=A_PX+"eqBmp";
      if(ObjectFind(0,bmp)<0)
        {
         ObjectCreate(0,bmp,OBJ_BITMAP_LABEL,0,0,0);
         ObjectSetInteger(0,bmp,OBJPROP_CORNER,CORNER_LEFT_UPPER);
         ObjectSetInteger(0,bmp,OBJPROP_BACK,false);
         ObjectSetInteger(0,bmp,OBJPROP_SELECTABLE,false);
         ObjectSetInteger(0,bmp,OBJPROP_HIDDEN,true);
        }
      ObjectSetInteger(0,bmp,OBJPROP_XDISTANCE,x);
      ObjectSetInteger(0,bmp,OBJPROP_YDISTANCE,y);
      ObjectSetInteger(0,bmp,OBJPROP_XSIZE,w);
      ObjectSetInteger(0,bmp,OBJPROP_YSIZE,h);
      ObjectSetString(0,bmp,OBJPROP_BMPFILE,0,m_eq_res_name);
      ObjectSetString(0,bmp,OBJPROP_BMPFILE,1,m_eq_res_name);
     }
  }


void Ax_EquityPanel(int x,int y,int w,int h)
  {
   A_Rect(A_PX+"eqBg",x,y,w,h,A_PANEL,A_BORDER);
   double net_pl=AccountBalance()-m_eq_start_balance;
   string vtxt; color nc;
   if(MathAbs(net_pl)<0.005) { vtxt="$0.00"; nc=A_WHITE; }
   else { vtxt=(net_pl>=0.0?"+$":"-$")+DoubleToString(MathAbs(net_pl),2); nc=(net_pl>0.0)?A_GREEN:A_RED; }
   A_Txt(A_PX+"eqH","EQUITY CURVE",x+14,y+12,A_WHITE,11,true,"Segoe UI");
   A_Txt(A_PX+"eqV",vtxt,x+152,y+12,nc,11,true,"Consolas");
   double roi=(m_eq_start_balance>0.0)?(net_pl/m_eq_start_balance)*100.0:0.0;
   A_Txt(A_PX+"eqR","ROI "+StringFormat("%+.2f%%",roi),x+14,y+28,A_LABEL,8,true,"Consolas");A_Txt(A_PX+"eqR","ROI "+StringFormat("%+.2f%%",roi),x+14,y+28,A_LABEL,8,true,"Consolas");

   //--- TF window segmented control (mockup chips)
   string tfl[10]={"M1","M5","M15","M30","H1","H4","D1","W1","MN","ALL"};
   int chw=(w>820)?34:30, chh=18;
   int sx=x+w-10-(10*chw+9*3);
   if(sx<x+240) sx=x+240;
   for(int i=0;i<10;i++)
     {
      bool sel=(m_ax_tf_sel==i);
      A_Btn(A_PX+"bTF"+IntegerToString(i),tfl[i],sx+i*(chw+3),y+10,chw,chh,
            sel?A_ICE:A_CARD,sel?A_DARKTXT:A_LABEL,A_BORDER,7);
     }

   int rx=x+10, ry=y+44, rw=w-20, rh=h-54;
   Ax_EqRaster(rx,ry,rw,rh);
  }

//+------------------------------------------------------------------+
//| COUNTDOWN (header chip) - refreshed every second                  |
//+------------------------------------------------------------------+
void Arctic_RenderCountdown()
  {
   if(ObjectFind(0,A_PX+"hTime")<0) return;
   ObjectSetString(0,A_PX+"hTime",OBJPROP_TEXT,TimeToString(TimeCurrent(),TIME_SECONDS));

   long now=(long)TimeCurrent();
   int period_s=(int)Period()*60;
   if(period_s<=0) period_s=60;
   datetime bt=0;
   if(Period()==PERIOD_W1)
     {
      int dow=TimeDayOfWeek(TimeCurrent());
      int back=(dow==0)?6:(dow-1);
      bt=TimeCurrent()-(datetime)(back*86400+(int)(now%86400));
     }
   else if(Period()==PERIOD_D1 || Period()==PERIOD_MN1)
     {
      bt=iTime(Symbol(),Period(),0);
      int approx=(Period()==PERIOD_D1)?86400:2592000;
      if(bt<=0) bt=(datetime)(now-(now%approx));
     }
   else
      bt=(datetime)(now-(now%period_s));

   int left=period_s-(int)(TimeCurrent()-bt);
   if(bt<=0) left=0;
   if(left<0) left=0;
   if(left>period_s) left=period_s;
   string txt;
   if(period_s>=3600) txt=StringFormat("%02d:%02d:%02d",left/3600,(left%3600)/60,left%60);
   else               txt=StringFormat("%02d:%02d",left/60,left%60);
   bool hot=(left<=60);
   if(ObjectFind(0,A_PX+"hCd")>=0)
     {
      ObjectSetString(0,A_PX+"hCd",OBJPROP_TEXT,X9PeriodLabel()+" "+txt);
      ObjectSetInteger(0,A_PX+"hCd",OBJPROP_COLOR,hot?A_RED:A_ICE_B);
     }
   ChartRedraw(0);
  }


//+------------------------------------------------------------------+
//| RENDER ALL - mockup #10 layout: header / KPI / risk / hero curve  |
//| + analyser / 3x3 tiles / button bar                              |
//+------------------------------------------------------------------+
void Arctic_RenderAll()
  {
   Arctic_CleanOnce();
   int W=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   int H=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   if(W<800) W=1280;
   if(H<500) H=760;

   int M=12;
   int head_h=56;
   int kpi_h=(H>=720)?84:72;
   int risk_h=36;
   int btn_h=36;

   //--- full-bleed backdrop (mockup #10 shows a solid dark canvas)
   A_Rect(A_PX+"bg",0,0,W,H,A_BG,A_BG);

   Ax_Header(0,0,W);

   int y=head_h+10;
   Ax_KpiRow(M,y,W-2*M,kpi_h);
   y+=kpi_h+10;
   Ax_RiskStrip(M,y,W-2*M);
   y+=risk_h+12;

   int btn_y=H-12-btn_h;
   int main_bot=btn_y-12;
   int main_h=main_bot-y;

   int pa_w=W*22/100;
   if(pa_w<250) pa_w=250;
   if(pa_w>360) pa_w=360;
   int left_w=W-2*M-pa_w-12;

   int eq_h=main_h*44/100;
   if(eq_h<120) eq_h=120;
   if(InpShowEquityPanel)
     {
      Ax_EquityPanel(M,y,left_w,eq_h);
      Ax_Tiles(M,y+eq_h+10,left_w,main_h-eq_h-10);
     }
   else
      Ax_Tiles(M,y,left_w,main_h);

   if(InpShowProfitPanel)
      Ax_Analyser(M+left_w+12,y,pa_w,main_h);

   Ax_Buttons(M,btn_y,left_w,btn_h);

   Arctic_RenderCountdown();
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| LEGACY WIPE - remove every old drawing before rendering          |
//+------------------------------------------------------------------+
void Arctic_CleanOnce()
  {
   if(g_arctic_wiped) return;
   g_arctic_wiped=true;
   ObjectsDeleteAll(0,A_PX);
   ObjectsDeleteAll(0,"GUI_");
   ObjectsDeleteAll(0,"EQ_");
   ObjectsDeleteAll(0,"PA_");
   ObjectsDeleteAll(0,"CD_");
   ObjectsDeleteAll(0,"H9_");
   ObjectsDeleteAll(0,"X9_");
   ObjectsDeleteAll(0,"SKIN_");
   ObjectsDeleteAll(0,"DASH_");
  }

void Arctic_CleanAllObjects()
  {
   ObjectsDeleteAll(0,A_PX);
   ObjectsDeleteAll(0,"GUI_");
   ObjectsDeleteAll(0,"EQ_");
   ObjectsDeleteAll(0,"PA_");
   ObjectsDeleteAll(0,"CD_");
   ObjectsDeleteAll(0,"H9_");
   ObjectsDeleteAll(0,"X9_");
   ObjectsDeleteAll(0,"SKIN_");
   ObjectsDeleteAll(0,"DASH_");
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| INIT                                                               |
//+------------------------------------------------------------------+
void Arctic_Init()
  {
   g_arctic_wiped=false;
   Arctic_CleanOnce();
   if(!IsTesting() && !IsOptimization() && GlobalVariableCheck(m_gv_prefix+"STOP"))
     {
      g_trading_stopped=(GlobalVariableGet(m_gv_prefix+"STOP")>0.5);
      m_user_paused=g_trading_stopped;
     }
   if(InpMagicNumber==909090)
     {
      InpMagicNumber=777777;
      Print("GOLD X9 ARCTIC: stale 909090 preset detected -> Magic forced to 777777.");
     }
   EventSetTimer(1);
   ChartSetInteger(0,CHART_SHOW_DATE_SCALE,false);
   ChartSetInteger(0,CHART_SHOW_PRICE_SCALE,false);
   SeedEquityHistory();
   BuildDailyProfitStats(true);
   BuildPeriodStats(true);
   Arctic_RenderAll();
  }

//+------------------------------------------------------------------+
//| EVENT HANDLER                                                      |
//+------------------------------------------------------------------+
bool Arctic_HandleEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(id!=CHARTEVENT_OBJECT_CLICK)
      return false;
   if(StringFind(sparam,A_PX)!=0)
      return false;

   //--- master STOP TRADING switch (pill + label)
   if(sparam==A_PX+"bStop" || sparam==A_PX+"bStopT" || sparam==A_PX+"bStopK")
     {
      g_trading_stopped=!g_trading_stopped;
      m_user_paused=g_trading_stopped;
      if(!IsTesting() && !IsOptimization())
         GlobalVariableSet(m_gv_prefix+"STOP",g_trading_stopped?1.0:0.0);
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      Print(g_trading_stopped?"GOLD X9 ARCTIC: TRADING STOPPED by user (settings)."
                             :"GOLD X9 ARCTIC: TRADING RESUMED by user (settings).");
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bPause")
     {
      m_user_paused=!m_user_paused;
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      Print(m_user_paused?"GOLD X9 ARCTIC: TRADING PAUSED.":"GOLD X9 ARCTIC: TRADING RESUMED.");
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bLvls")
     {
      m_show_swing_lines=!m_show_swing_lines;
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      if(!m_show_swing_lines) ObjectsDeleteAll(0,SWING_PREFIX);
      else RenderSwingLines();
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bCBuy")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      ClosePositionsByType(OP_BUY);
      SyncClosedTradeEquityCurve(true);
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bCSell")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      ClosePositionsByType(OP_SELL);
      SyncClosedTradeEquityCurve(true);
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bDel")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      DeleteAllPendingOrders();
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bCAll")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      CloseAllPositionsAndOrders();
      SyncClosedTradeEquityCurve(true);
      Print("GOLD X9 ARCTIC: CLOSE ALL executed.");
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bBE")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      ApplyBreakevenAll();
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bTrail")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      ApplyTrailingAll();
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bSave")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      GenerateBacktestHtmlReport(true);
      return true;
     }
   if(sparam==A_PX+"bRef")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      Arctic_CleanAllObjects();
      g_arctic_wiped=true;
      SeedEquityHistory();
      BuildDailyProfitStats(true);
      BuildPeriodStats(true);
      Arctic_RenderAll();
      return true;
     }
   if(sparam==A_PX+"bReset")
     {
      ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
      ResetHaltAndResumeTrading();
      g_trading_stopped=false;
      if(!IsTesting() && !IsOptimization())
         GlobalVariableSet(m_gv_prefix+"STOP",0.0);
      Arctic_RenderAll();
      return true;
     }
   for(int i=0;i<10;i++)
     {
      if(sparam==A_PX+"bTF"+IntegerToString(i))
        {
         m_ax_tf_sel=i;
         ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
         Arctic_RenderAll();
         return true;
        }
     }
   return false;
  }
//+------------------------------------------------------------------+
