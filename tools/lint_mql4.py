#!/usr/bin/env python3
"""Static sanity checks for the Gold X9 premium UI port.

MetaEditor is not available in this environment, so this script is the
best-effort substitute: it strips comments/strings and reports brace &
paren balance, duplicate definitions, calls to symbols that are neither
defined nor MQL4 built-ins, and MT5-only constructs.
"""
import re, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
EA   = ROOT / "Gold_X9_EA_MT4-v5.44_Arctic.mq4"
INC  = ROOT / "MQL4/Include/Gold_X9_UI_Premium.mqh"

BUILTINS = set("""if for while switch return sizeof ArraySize ArrayResize ArrayCopy ArrayInitialize
Print PrintFormat OrderSelect OrderClose OrderModify OrderSend OrderDelete OrderTicket
OrderProfit OrderSwap OrderCommission OrderLots OrderType OrderOpenPrice OrderStopLoss
OrderTakeProfit OrderMagicNumber OrderSymbol OrderComment OrderOpenTime OrderCloseTime
OrdersTotal OrdersHistoryTotal MathAbs MathMax MathMin MathRound MathFloor MathCeil
MathSqrt MathPow MathLog MathLog10 MathCos MathSin MathArccos MathArcsin MathRand MathSrand
MathMod MathIsValidNumber MathExp StringLen StringSubstr StringFind StringFormat
IntegerToString DoubleToString TimeToString TimeToStruct TimeCurrent TimeLocal
TimeDayOfWeek TimeHour TimeMinute TimeYear TimeMonth TimeDay AccountBalance AccountEquity
AccountFreeMargin AccountMargin AccountNumber AccountProfit AccountCurrency AccountCompany
AccountLeverage Symbol Digits Point Bid Ask Time Open High Low Close Volume
GlobalVariableCheck GlobalVariableGet GlobalVariableSet GlobalVariableDel ObjectCreate
ObjectDelete ObjectsDeleteAll ObjectFind ObjectName ObjectType ObjectsTotal ObjectSetInteger ObjectSetDouble ObjectSetString
ObjectGetInteger ObjectGetDouble ObjectGetString ObjectMove ObjectSetText ChartSetInteger
ChartGetInteger ChartRedraw ChartSetSymbolPeriod ChartID ChartSymbol ChartPeriod
ResourceCreate ResourceFree EventSetTimer EventKillTimer EventSetMillisecondTimer Sleep
GetTickCount IsTesting IsVisualMode IsOptimization IsDemo IsConnected TerminalInfoString
Comment GetLastError ResetLastError iTime iClose iOpen iHigh iLow iBars Bars iHighest iLowest
NormalizeDouble StringTrimLeft StringTrimRight StringReplace StringConcatenate DoubleToStr
StrToDouble FileOpen FileClose FileIsExist FileWriteString FileReadString FileSeek FileFlush
MarketInfo Period PeriodSeconds SymbolInfoDouble SymbolInfoInteger CharToStr StringSplit
StringToInteger WindowFind RefreshRates AccountFreeMarginCheck
ChartTimePriceToXY ChartXYToTimePrice""".split())

MT5_ONLY = ["PositionSelect(", "PositionGetDouble(", "CopyBuffer(",
            "ArraySetAsSeries(", "iCustom(", "IndicatorRelease(",
            "ENUM_ORDER_TYPE", "MqlTick", "OnTradeTransaction("]


def strip(src: str) -> str:
    # strings first: a URL inside a string must not be read as a comment
    t = re.sub(r'"(\\.|[^"\\])*"', '""', src)
    t = re.sub(r"C'[^']*'", "''", t)
    t = re.sub(r"/\*.*?\*/", "", t, flags=re.S)
    t = re.sub(r"//[^\n]*", "", t)
    return t


def main() -> int:
    ea  = EA.read_text(encoding="utf-8", errors="replace")
    inc = INC.read_text(encoding="utf-8", errors="replace")
    core = ea.split("#include <Gold_X9_UI_Premium.mqh>")[0]
    full = core + "\n" + inc
    t = strip(full)
    fails = 0

    for name, text in (("EA", strip(core)), ("include", strip(inc))):
        bal, par = text.count("{") - text.count("}"), text.count("(") - text.count(")")
        print(f"{name:8s} braces={bal:+d} parens={par:+d} lines={len(text.splitlines())}")
        fails += (bal != 0) + (par != 0)

    for bad in MT5_ONLY:
        if bad in t:
            print("MT5-only construct found:", bad)
            fails += 1

    # definitions only: drop prototype lines (they end with ';')
    body = "\n".join(l for l in t.splitlines() if not l.rstrip().endswith(";"))
    fns = re.findall(
        r"^(?:void|int|double|bool|string|long|datetime|color|uint|uchar|ushort|float)"
        r"\s+([A-Za-z_]\w*)\s*\(", body, re.M)
    # overloading by arity is legal in MQL4: compare full signatures
    sigs = re.findall(
        r"^(?:void|int|double|bool|string|long|datetime|color|uint|uchar|ushort|float)"
        r"\s+([A-Za-z_]\w*\s*\([^)]*\))", body, re.M)
    sigs = [" ".join(s.split()) for s in sigs]
    dupes = {n for n in sigs if sigs.count(n) > 1}
    if dupes:
        print("duplicate definitions:", sorted(dupes))
        fails += 1

    calls = set(re.findall(r"\b([A-Za-z_]\w*)\s*\(", t))
    defined = set(fns)
    unknown = sorted(c for c in calls if c not in defined and c not in BUILTINS
                     and not c.isupper() and len(c) > 2)
    unknown = [u for u in unknown if not u.startswith("Arctic_")]
    print("unresolved calls (should be none):", unknown)
    fails += bool(unknown)

    # --- ResourceCreate(const string &name, const uint &data[], uint w, uint h,
    # ---                 uint xoff=0, uint yoff=0, uint xsize=0,
    # ---                 ENUM_COLOR_FORMAT fmt=COLOR_FORMAT_XRGB_NOALPHA)
    # --- There is NO data_height parameter.  8 args max, 2 args min.
    for m in re.finditer(r"ResourceCreate\(([^;]*?)\)\s*\)", t, re.S):
        args = [a for a in m.group(1).split(",") if a.strip()]
        if not (2 <= len(args) <= 8):
            print("ResourceCreate with %d args (max 8):" % len(args),
                  " ".join(m.group(1).split())[:70])
            fails += 1
        elif len(args) == 8 and "COLOR_FORMAT" not in args[-1]:
            print("ResourceCreate: 8th argument must be the colour format")
            fails += 1

    # --- ResourceFree(const string &name) has ONE argument in MQL4
    for m in re.finditer(r"ResourceFree\(([^;]*?)\)\s*;", t, re.S):
        args = [a for a in m.group(1).split(",") if a.strip()]
        if len(args) != 1:
            print("ResourceFree with %d args (MQL4 takes 1):" % len(args))
            fails += 1

    # --- colour literals are not constant expressions for initialisers
    for i, line in enumerate(t.splitlines(), 1):
        if re.search(r"\b(color|uint)\s+\w+\s*\[[^\]]*\]\s*=\s*\{[^}]*C'", line):
            print("colour literal in initialiser list, line", i)
            fails += 1

    # --- lone prototypes: with #property strict MetaEditor can read a bare
    # --- declaration as an #import declaration and flags the lines around it
    for label, text in (("include", inc),):
        for i, line in enumerate(text.splitlines(), 1):
            if re.match(r"^(void|int|double|bool|string|color|uint|long|datetime)\s+\w+\s*\([^)]*\)\s*;\s*$", line):
                print(f"lone prototype [{label}] line {i}: {line.strip()[:70]}")
                fails += 1

    # --- local array declared but never assigned. This is the check that
    # --- would have caught the 'rvc' fault before MetaEditor did: the array
    # --- was read in a loop but never written, so the panel threw an
    # --- array-out-of-range at runtime and blanked the whole dashboard.
    for label, text in (("EA", t), ("include", inc)):
        # only LOCAL declarations: at least 3 leading spaces puts them inside a
        # function body (the file's globals sit at column 0)
        decl = re.compile(r"^ {3,}(?:string|color|int|double|bool|uint|long)\s+"
                          r"(\w+)\[\d+\](?:\s*,\s*(\w+)\[\d+\])?;", re.M)
        for m in decl.finditer(text):
            for name in (m.group(1), m.group(2)):
                if not name:
                    continue
                tail = text[m.end():m.end() + 6000]
                if (re.search(r"\b" + name + r"\[0\]\s*=", tail)
                        or re.search(r"ArrayInitialize\(\s*" + name, tail)
                        or re.search(r"ArrayCopy\(\s*" + name, tail)
                        or re.search(r"ArrayResize\(\s*" + name, tail)):
                    continue
                line = text[:m.start()].count("\n") + 1
                print(f"local array never assigned [{label}] line {line}: {name}")
                fails += 1

    # --- no click hotspot may cover the chart plot window: an OBJ_BUTTON over
    # --- the candles would eat the wheel (zoom) and drag (scroll). Every
    # --- PU_HotCreate() source rect must come from a button layout array, never
    # --- from L_plot.
    for m in re.finditer(r"PU_HotCreate\([^;]*?L_plot", inc, re.S):
        line = inc[:m.start()].count("\n") + 1
        print("hotspot covers the plot window, line", line)
        fails += 1

    # --- the single-file distribution build must be structurally identical to
    # --- the EA+include pair. It exists so nobody ever compiles a stale
    # --- MQL4\\Include\\ .mqh again.
    single = ROOT / "Gold_X9_EA_MT4-v5.44_Arctic_SINGLE.mq4"
    if single.exists():
        sg = strip(single.read_text(encoding="utf-8", errors="replace"))
        bal = sg.count("{") - sg.count("}")
        par = sg.count("(") - sg.count(")")
        print(f"single   braces={bal:+d} parens={par:+d} lines={len(sg.splitlines())}")
        fails += (bal != 0) + (par != 0)
        if "#include <Gold_X9_UI_Premium.mqh>" in sg:
            print("single-file build still includes the .mqh")
            fails += 1
        sb = "\n".join(l for l in sg.splitlines() if not l.rstrip().endswith(";"))
        ssigs = re.findall(
            r"^(?:void|int|double|bool|string|long|datetime|color|uint|uchar|ushort|float)"
            r"\s+([A-Za-z_]\w*\s*\([^)]*\))", sb, re.M)
        ssigs = [" ".join(x.split()) for x in ssigs]
        sdupes = {n for n in ssigs if ssigs.count(n) > 1}
        if sdupes:
            print("single-file duplicate definitions:", sorted(sdupes))
            fails += 1

    print("\nRESULT:", "PASS" if fails == 0 else f"{fails} problem(s)")
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
