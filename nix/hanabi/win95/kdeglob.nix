{ ... }:

{
  xdg.configFile."kdeglobals" = {
    force = true;
    text = ''
      [Icons]
      Theme=Chicago95

      [General]
      ColorScheme=Chicago95

      [Colors:Window]
      BackgroundNormal=192,192,192
      BackgroundAlternate=223,223,223
      ForegroundNormal=0,0,0
      ForegroundInactive=128,128,128
      ForegroundActive=0,0,128
      ForegroundLink=0,0,255
      ForegroundVisited=128,0,128
      ForegroundNegative=192,0,0
      ForegroundNeutral=128,128,0
      ForegroundPositive=0,128,0
      DecorationFocus=0,0,128
      DecorationHover=0,0,128

      [Colors:Button]
      BackgroundNormal=192,192,192
      BackgroundAlternate=223,223,223
      ForegroundNormal=0,0,0
      ForegroundInactive=128,128,128
      ForegroundActive=0,0,128
      DecorationFocus=0,0,128
      DecorationHover=0,0,128

      [Colors:View]
      BackgroundNormal=255,255,255
      BackgroundAlternate=240,240,240
      ForegroundNormal=0,0,0
      ForegroundInactive=128,128,128
      ForegroundActive=0,0,128
      ForegroundLink=0,0,255
      ForegroundVisited=128,0,128
      DecorationFocus=0,0,128
      DecorationHover=0,0,128

      [Colors:Selection]
      BackgroundNormal=0,0,128
      BackgroundAlternate=0,0,128
      ForegroundNormal=255,255,255
      ForegroundInactive=255,255,255
      ForegroundActive=255,255,255
      DecorationFocus=0,0,128
      DecorationHover=0,0,128

      [Colors:Tooltip]
      BackgroundNormal=255,255,220
      BackgroundAlternate=255,255,220
      ForegroundNormal=0,0,0
      ForegroundInactive=128,128,128
      ForegroundActive=0,0,128
      DecorationFocus=0,0,128
      DecorationHover=0,0,128
    '';
  };
}
