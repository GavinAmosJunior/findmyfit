# Portfolio kit

Makes the pictures and videos for a portfolio page or a store listing, from the app as it is now.

```bash
PORTFOLIO_OUT=FindMyFit-Portfolio/screens flutter test tool/portfolio     # 26 screens, light and dark
tool/demo_reels/record.sh <simulator udid> <clips folder>                 # 3 recordings
REEL_BY= flutter test tool/showreel/render_test.dart                      # the film, then ffmpeg (see its README)
tool/portfolio/wide.sh <clips folder> <stage folder> <out folder>         # the recordings inside iPhones
```

The result, `FindMyFit-Portfolio/`, stays on this Mac (git ignores it). Its README lists the facts to use and what not to claim.
