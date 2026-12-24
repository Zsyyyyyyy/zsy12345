# 章节数据驱动生成器：骨架取自 ch13.html，章节内容取自 _data.json
$base = "Z:\home\zsy\project\zsy12345\modules\arch"
$tpl = Get-Content -LiteralPath (Join-Path $base "ch13.html") -Raw -Encoding UTF8
$data = Get-Content -LiteralPath (Join-Path $base "_data.json") -Raw -Encoding UTF8 | ConvertFrom-Json

function MetaTag($m){ switch($m){ "选择" { '<span class="tag mc">选择</span>' } "案例" { '<span class="tag case">案例</span>' } "论文" { '<span class="tag essay">论文</span>' } default {""} } }
foreach ($c in $data) {
  $html = $tpl

  # ---- 元数据 ----
  $html = $html.Replace('CH.13 · LAYERED ARCHITECTURE', "CH.$($c.nav) · $($c.nameEn)")
  $html = $html.Replace('CH.13', "CH.$($c.nav)")
  $html = $html.Replace('第13章 · 层次式架构设计考点手册', "第$($c.nav)章 · $($c.name)考点手册")
  $html = $html.Replace('arch13-mastered', "$($c.key)-mastered")
  $html = $html.Replace('arch13-quiz-best', "$($c.key)-quiz-best")
  $html = $html.Replace('<div class="brand-mark">13</div>', "<div class=`"brand-mark`">$($c.nav)</div>")
  $html = $html.Replace('层次式架构考点手册', "$($c.name)考点手册")
  $html = $html.Replace('SYSTEM ARCHITECT · CH.13', "SYSTEM ARCHITECT · CH.$($c.nav)")
  $html = [regex]::Replace($html, '(?s)<meta name="description"[^>]*>', "<meta name=`"description`" content=`"系统架构设计师第$($c.nav)章$($c.name)考点手册。`">")

  # ---- Hero 标题/描述/统计 ----
  $html = [regex]::Replace($html, '(?s)<h1>第13章<br>.*?</h1>', "<h1>第$($c.nav)章<br><span class=`"grad`">$($c.h1)</span><br>$($c.sub)</h1>")
  $html = [regex]::Replace($html, '(?s)<p class="hero-desc">.*?</p>', "<p class=`"hero-desc`">$($c.desc)</p>", 1)
  $html = [regex]::Replace($html, '(?s)<div class="hero-tags">.*?<div class="hero-panel">', "<div class=`"hero-tags`">`n        $($c.heroTags)`n      </div>`n    </div>`n    <div class=`"hero-panel`">", 1)
  $html = $html.Replace('<div class="hstat"><b>12</b><span>核心考点卡</span></div>', "<div class=`"hstat`"><b>$($c.hstat)</b><span>核心考点卡</span></div>")
  $html = $html.Replace('<div class="hstat"><b>3</b><span>对比汇总表</span></div>', "<div class=`"hstat`"><b>$($c.cmp)</b><span>对比汇总表</span></div>")
  $html = $html.Replace('<div class="hstat"><b>6</b><span>速记口诀</span></div>', "<div class=`"hstat`"><b>$($c.mnCount)</b><span>速记口诀</span></div>")

  # ---- 章节地图 chips ----
  $chipHtml = ($c.chips | ForEach-Object { "<button class=`"chip`" data-go=`"$($_.go)`"><b>$($_.b)</b>$($_.t)</button>" }) -join "`n    "
  $html = [regex]::Replace($html, '(?s)<div class="chmap" id="chmap">.*?</div>', "<div class=`"chmap`" id=`"chmap`">`n    $chipHtml`n  </div>", 1)

  # ---- 卡片：重建 #points 段内整个 sec-grid ----
  $cardBlocks = @()
  foreach($x in $c.cards){
    $metaTags = ($x.tags | ForEach-Object { MetaTag $_ }) -join ""
    $star = "★"*[int]$x.star + '<span class="off">' + ("★"*(3-[int]$x.star)) + '</span>'
    $type = $x.type
    $cardBlocks += @"
<article class="card reveal" id="$($x.id)" data-freq="$($x.freq)" data-type="$type">
  <div class="card-top">
    <span class="card-no">$($x.no)</span>
    <div class="card-title"><h3>$($x.title)</h3><span class="ref">$($x.ref)</span></div>
    <span class="stars">$star</span>
  </div>
  <div class="card-meta">$metaTags<button class="mbtn">标记掌握</button></div>
  $($x.body)
</article>
"@
  }
  $cardHtml = $cardBlocks -join "`n      "
  $pointsSeg = [regex]::Match($html, '(?s)<section id="points">.*?</section>').Value
  $pointsNew = [regex]::Replace($pointsSeg, '(?s)<div class="sec-grid">.*?</section>', "<div class=`"sec-grid`">`n    <div class=`"sec-block wide`">`n      <div class=`"cards`">`n      $cardHtml`n      </div>`n    </div>`n  </div>`n</section>", 1)
  $html = $html.Replace($pointsSeg, $pointsNew)

  # ---- 对比表：重建 #compare 段内 cards ----
  $cmpBlocks = @()
  foreach($x in $c.comp){
    $head = ($x.cols | ForEach-Object { "<th>$_</th>" }) -join ""
    $rows = ($x.rows | ForEach-Object { $td=($_ | ForEach-Object { "<td>$_</td>" }) -join ""; "<tr>$td</tr>" }) -join ""
    $cmpBlocks += @"
<article class="card wide reveal cmp">
  <div class="card-top">
    <span class="card-no">$($x.no)</span>
    <div class="card-title"><h3>$($x.title)</h3></div>
  </div>
  <div class="tbl-scroll"><table>
    <thead><tr>$head</tr></thead>
    <tbody>$rows</tbody>
  </table></div>
</article>
"@
  }
  $cmpHtml = $cmpBlocks -join "`n    "
  $cmpSeg = [regex]::Match($html, '(?s)<section id="compare">.*?</section>').Value
  $cmpNew = [regex]::Replace($cmpSeg, '(?s)<div class="cards">.*?</div>\s*</section>', "<div class=`"cards`">`n    $cmpHtml`n  </div>`n</section>", 1)
  $html = $html.Replace($cmpSeg, $cmpNew)

  # ---- 图解：重建 #diagrams 段，纵向分层图参数化 ----
  function LayerSvg($nodes,$title){
    $colors=@("#3f8cff","#ffb224","#8f7bff","#3ddc97","#f46bcb","#2fd4f5")
    $y=24; $rects=@(); $i=0
    foreach($n in $nodes){
      $c=$colors[$i % $colors.Count]
      $rects += "<rect x='70' y='$y' width='320' height='52' rx='10' fill='#101c33' stroke='$c' stroke-width='1.5'/>"
      $rects += "<text x='230' y='$($y+23)' text-anchor='middle' class='svg-label' font-weight='700'>$($n[0])</text>"
      $rects += "<text x='230' y='$($y+41)' text-anchor='middle' class='svg-small'>$($n[1])</text>"
      if($i -lt $nodes.Count-1){ $rects += "<line x1='230' y1='$($y+52)' x2='230' y2='$($y+74)' stroke='#2fd4f5' stroke-width='2' marker-end='url(#arrD)'/>" }
      $y += 74; $i++
    }
    $body=$rects -join "`n        "
    "<svg viewBox='0 0 460 320' role='img' aria-label='$title'><defs><marker id='arrD' viewBox='0 0 10 10' refX='9' refY='5' markerWidth='7' markerHeight='7' orient='auto-start-reverse'><path d='M0 0L10 5L0 10z' fill='#2fd4f5'/></marker></defs>`n        $body`n      </svg>"
  }
  $diagBlocks = ($c.diagrams | ForEach-Object {
    $svg = LayerSvg $_.nodes $_.title
    "<div class='dpanel reveal'><h3>$($_.title)</h3><p class='dsub'>$($_.sub)</p>`n      $svg`n    </div>"
  }) -join "`n    "
  $diagSeg = [regex]::Match($html, '(?s)<section id="diagrams">.*?</section>').Value
  $diagNew = [regex]::Replace($diagSeg, '(?s)<div class="diagrams">.*?</div>\s*</section>', "<div class=`"diagrams`">`n    $diagBlocks`n  </div>`n</section>", 1)
  $html = $html.Replace($diagSeg, $diagNew)

  # ---- 各段副标题 / 考法提示 ----
  $html = [regex]::Replace($html, '(?s)<div class="hero-note">.*?</div>', "<div class=`"hero-note`">$($c.heroNote)</div>", 1)
  $html = [regex]::Replace($html, '(?s)(<span class="sub">)按教程 13\.1 – 13\.7 展开(</span>)', "`$1$($c.pointsSub)`$2")
  $html = [regex]::Replace($html, '(?s)(<div class="sec-head"><span class="no">SEC.03</span><h2>两张必考图</h2><span class="sub">).*?(</span>)', "`$1$($c.diagramSub)`$2")
  $html = [regex]::Replace($html, '(?s)(<div class="sec-head"><span class="no">SEC.06</span><h2>论文专题备考</h2><span class="sub">).*?(</span>)', "`$1$($c.essaySub)`$2")
  $mnBlocks = ($c.mn | ForEach-Object {
    "<div class=`"mn reveal`"><h4>$($_.h)</h4><div class=`"verse`">$($_.v)</div><p>$($_.p)</p></div>"
  }) -join "`n    "
  $mnSeg = [regex]::Match($html, '(?s)<section id="mnemonics">.*?</section>').Value
  $mnNew = [regex]::Replace($mnSeg, '(?s)<div class="mn-grid">.*?</div>\s*</section>', "<div class=`"mn-grid`">`n    $mnBlocks`n  </div>`n</section>", 1)
  $html = $html.Replace($mnSeg, $mnNew)

  # ---- 论文专题：重建 #essay 段内 essay-grid（整段 section 内替换）----
  $pts = ($c.essayPoints | ForEach-Object { "<li>$_</li>" }) -join "`n        "
  $essayGrid = "<div class=`"essay-grid`">`n    <div class=`"epanel reveal`"><h3><span class=`"eb`"></span>本章与论文的关联</h3><ul><li>$($c.essay)</li></ul></div>`n    <div class=`"epanel reveal`"><h3><span class=`"eb`"></span>写作提分要点</h3><ul>`n        $pts`n      </ul></div>`n  </div>"
  $essaySeg = [regex]::Match($html, '(?s)<section id="essay">.*?</section>(?=\s*<footer|\s*<aside|\s*</div>)').Value
  $essayHead = [regex]::Match($essaySeg, '(?s)^.*?<div class="essay-grid">').Value
  $essayNew = $essayHead.Replace('<div class="essay-grid">',$essayGrid) + "`n</section>"
  $html = $html.Replace($essaySeg, $essayNew)

  # ---- 右侧笔记：清空模板预置内容（保留四个空白笔记位）----
  $noteSeg = [regex]::Match($html, '(?s)<div class="np-body">.*?</div>\s*</aside>').Value
  $noteNew = '<div class="np-body">
    <div class="np-item"><div class="np-label"><b>一</b></div><div class="np-note" data-note="n1"></div></div>
    <div class="np-item"><div class="np-label"><b>二</b></div><div class="np-note" data-note="n2"></div></div>
    <div class="np-item"><div class="np-label"><b>三</b></div><div class="np-note" data-note="n3"></div></div>
    <div class="np-item"><div class="np-label"><b>四</b></div><div class="np-note" data-note="n4"></div></div>
  </div>
</aside>'
  $html = $html.Replace($noteSeg, $noteNew)

  # ---- 页脚章节名 ----
  $html = [regex]::Replace($html, '(?s)第13章整理', "第$($c.nav)章整理")

  # ---- 题库 ----
  $qBlocks = @()
  foreach($q in $c.quiz){
    $opts = ($q.o | ForEach-Object { "`"$_`"" }) -join ","
    $qBlocks += " {tag:`"$($q.tag)`",q:`"$($q.q)`",o:[$opts],a:$($q.a),e:`"$($q.e)`"}"
  }
  $qJson = $qBlocks -join ",`n "
  $html = [regex]::Replace($html, '(?s)var QUESTIONS=\[.*?\];', "var QUESTIONS=[`n $qJson`n];", 1)

  # ---- 论文专题 ----
  $essayHtml = "<div class=`"epanel reveal`"><h3><span class=`"eb`"></span>本章与论文的关联</h3><ul><li>$($c.essay)</li></ul></div>"
  $html = [regex]::Replace($html, '(?s)<div class="epanel reveal">\s*<h3><span class="eb"></span>典型三问结构（历年真题套路）</h3>.*?</ul>', $essayHtml, 1)

  # ---- 计数备注 ----
  $html = $html.Replace('显示 12 / 12', "显示 $($c.hstat) / $($c.hstat)")

  $out = Join-Path $base ("ch" + $c.no + ".html")
  Set-Content -LiteralPath $out -Value $html -Encoding UTF8
  Write-Output ("written ch{0}  cards={1} quiz={2} mn={3}" -f $c.no, $c.cards.Count, $c.quiz.Count, $c.mn.Count)
}
