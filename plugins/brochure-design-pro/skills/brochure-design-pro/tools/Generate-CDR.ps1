[CmdletBinding()]
param(
    [string]$OutputRoot,
    [string[]]$Ids,
    [string]$IdList,
    [string]$Project,
    [ValidateSet('Files','Book','Both')][string]$Mode = 'Files',
    [ValidatePattern('^CorelDRAW\.Application(\.\d+)?$')][string]$ProgId = 'CorelDRAW.Application.18',
    [switch]$ValidateOnly
)

$ErrorActionPreference = 'Stop'
$libraryPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'references\layout-library.json'
$library = Get-Content -LiteralPath $libraryPath -Raw -Encoding UTF8 | ConvertFrom-Json
$byId = @{}
foreach ($component in $library.components) { $byId[$component.id] = $component }

function Property-Names($object) {
    if ($null -ne $object) { $object.PSObject.Properties.Name }
}

function Get-Value($object, [string]$key, $default = $null) {
    if ($null -ne $object -and $null -ne $object.PSObject.Properties[$key]) {
        return $object.PSObject.Properties[$key].Value
    }
    return $default
}

function Assert-Range($value, [double]$min, [double]$max, [string]$key) {
    if (($value -isnot [ValueType]) -or ($value -is [bool]) -or $value -lt $min -or $value -gt $max) {
        throw "$key must be a number between $min and $max."
    }
}

if ($IdList) {
    if ($Ids) { throw 'Use either -Ids or -IdList.' }
    $Ids = $IdList.Split(',')
}
if ($Project -and $Ids) { throw 'Use either -Project or -Ids.' }
$settings = $null
$selected = @()
$assetRoot = $null
if ($Project) {
    $resolvedProject = (Resolve-Path -LiteralPath $Project).Path
    $assetRoot = Split-Path -Parent $resolvedProject
    $settings = Get-Content -LiteralPath $resolvedProject -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($settings.schema_version -ne 1 -or $settings.pages -isnot [array] -or $settings.pages.Count -eq 0) {
        throw 'Expected schema_version 1 and a nonempty array of composition pages.'
    }
    foreach ($property in (Property-Names $settings)) {
        if ($property -notin 'schema_version','name','page_width_mm','page_height_mm','bleed_mm','gutter_mm','binding','fonts','colors','pages') {
            throw "Unknown project field: $property"
        }
    }
    $selected = $settings.pages
} else {
    if (!$Ids) { $Ids = @($library.components | ForEach-Object id) }
    foreach ($id in $Ids) { $selected += [pscustomobject]@{ id=$id.Trim().ToUpperInvariant() } }
}

$pageWidth = Get-Value $settings 'page_width_mm' 210
$pageHeight = Get-Value $settings 'page_height_mm' 297
$bleed = Get-Value $settings 'bleed_mm' $library.bleed
$gutter = Get-Value $settings 'gutter_mm' $library.gutter
Assert-Range $pageWidth 100 650 'page_width_mm'
Assert-Range $pageHeight 100 650 'page_height_mm'
Assert-Range $bleed 0 20 'bleed_mm'
Assert-Range $gutter 0 40 'gutter_mm'
$binding = Get-Value $settings 'binding'
if ($binding -and $binding -notin 'saddle','perfect','hardcover','loose') { throw 'Unknown binding preset.' }
$fonts = @{}
foreach ($role in 'title','body','display') {
    $fontName = Get-Value $settings.fonts $role (Get-Value $library.fonts $role)
    if ($fontName -isnot [string] -or [string]::IsNullOrWhiteSpace($fontName)) { throw "Invalid font: $role" }
    $fonts[$role] = $fontName
}
foreach ($role in (Property-Names $settings.fonts)) {
    if (!$fonts.ContainsKey($role)) { throw "Unknown font role: $role" }
}
$colors = Get-Value $settings 'colors'
foreach ($role in (Property-Names $colors)) {
    if ($role -notin 'paper','ink','muted','accent','light','tone','line') { throw "Unknown color role: $role" }
    $channels = Get-Value $colors $role
    if ($channels -isnot [array] -or $channels.Count -ne 4) { throw "Expected CMYK values for $role." }
    foreach ($channel in $channels) {
        Assert-Range $channel 0 100 $role
        if ($channel -ne [int]$channel) { throw "CMYK requires integer channel values: $role" }
    }
}

$occurrences = @{}
$ready = [Collections.Generic.List[object]]::new()
foreach ($request in $selected) {
    foreach ($key in (Property-Names $request)) {
        if ($key -notin 'id','name','text','images') { throw "Unknown page field: $key" }
    }
    $id = $request.id
    if (!$id -or $id -isnot [string] -or !$byId.ContainsKey($id)) { throw "Unknown component ID: $id" }
    $component = $byId[$id]
    $id = $component.id
    $occurrences[$id] = 1 + [int]$occurrences[$id]
    $fileName = if ($occurrences[$id] -eq 1) { $id } else { '{0}-{1:D2}' -f $id,$occurrences[$id] }
    $name = Get-Value $request 'name' "$id $($component.name)"
    if ($name -isnot [string] -or $name.Length -gt 80 -or [string]::IsNullOrWhiteSpace($name)) {
        throw "Invalid CDR page name for $id."
    }
    $knownText = @{}
    $knownImages = @{}
    foreach ($shape in $component.objects) {
        if ($shape.kind -eq 'text') { $knownText[$shape.key] = $true }
        if ($shape.kind -eq 'frame') { $knownImages[$shape.key] = $shape.crop }
    }
    foreach ($slot in (Property-Names $request.text)) {
        $value = Get-Value $request.text $slot
        if (!$knownText.ContainsKey($slot) -or $value -isnot [string] -or $value.Length -gt 10000) {
            throw "Invalid text slot: $id/$slot."
        }
    }
    $images = @{}
    foreach ($slot in (Property-Names $request.images)) {
        if (!$knownImages.ContainsKey($slot)) { throw "Unknown image slot: $id/$slot." }
        $asset = Get-Value $request.images $slot
        $file = if ($asset -is [string]) { $asset } else { Get-Value $asset 'path' }
        if ($file -isnot [string] -or [string]::IsNullOrWhiteSpace($file) -or [IO.Path]::IsPathRooted($file)) {
            throw "Use a path relative to the project folder: $id/$slot."
        }
        $fullPath = [IO.Path]::GetFullPath((Join-Path $assetRoot $file))
        $rootWithTrailingSeparator = $assetRoot.TrimEnd('\') + '\'
        if (!$fullPath.StartsWith($rootWithTrailingSeparator, [StringComparison]::OrdinalIgnoreCase) -or
            !((Test-Path -LiteralPath $fullPath -PathType Leaf)) -or
            [IO.Path]::GetExtension($fullPath) -notin '.png','.jpg','.jpeg','.tif','.tiff') {
            throw "Image must be a local PNG, JPEG or TIFF inside the project folder: $id/$slot."
        }
        $crop = if ($asset -is [string]) { $knownImages[$slot] } else { Get-Value $asset 'crop' $knownImages[$slot] }
        if (@($crop).Count -ne 2) { throw "Expected two crop values: $id/$slot." }
        Assert-Range $crop[0] 0 1 "$id/$slot crop x"
        Assert-Range $crop[1] 0 1 "$id/$slot crop y"
        $images[$slot] = @{path=$fullPath; crop=$crop}
    }
    $ready.Add(@{component=$component; fileName=$fileName; name=$name; text=$request.text; images=$images})
}
if ($ValidateOnly) {
    Write-Output ("Validated {0} compositions ({1} logical pages)." -f $ready.Count,
        (($ready | ForEach-Object { $_.component.span } | Measure-Object -Sum).Sum))
    return
}

function New-Color($scheme,[string]$role) {
    $custom = Get-Value $colors $role
    $channels = if ($null -ne $custom) { $custom } else { (Get-Value $scheme $role).cmyk }
    return $app.CreateCMYKColor([int]$channels[0],[int]$channels[1],[int]$channels[2],[int]$channels[3])
}

function Set-Style($shape,$scheme,[string]$fill,[string]$stroke,[double]$width) {
    if ($null -eq $shape) { throw 'CorelDRAW returned an empty shape reference.' }
    if ($fill) { $shape.Fill.ApplyUniformFill((New-Color $scheme $fill)) }
    elseif ($null -ne $shape.Fill) { $shape.Fill.ApplyNoFill() }
    if ($stroke -and $width -gt 0) {
        $shape.Outline.Width = $width
        $shape.Outline.Color.CopyAssign((New-Color $scheme $stroke))
    } else { $shape.Outline.SetNoOutline() }
}

function New-Path($layer,$points,[bool]$closed,[double]$left,[double]$top,[double]$sx,[double]$sy) {
    $curve = $app.CreateCurve($doc)
    $start = $points[0]
    $sub = $curve.CreateSubPath(($left+$start[0]*$sx),($top-$start[1]*$sy))
    for ($i=1; $i -lt $points.Count; $i++) {
        $point = $points[$i]
        $null = $sub.AppendLineSegment(($left+$point[0]*$sx),($top-$point[1]*$sy))
    }
    $sub.Closed = $closed
    return $layer.CreateCurve($curve)
}

function New-Geometry($layer,$item,[double]$left,[double]$top,[double]$sx,[double]$sy) {
    if ($item.kind -eq 'path') { return New-Path $layer $item.points $item.closed $left $top $sx $sy }
    $x = $left+$item.x*$sx
    $y = $top-$item.y*$sy
    $w = $item.w*$sx
    $h = $item.h*$sy
    if ($item.kind -eq 'ellipse') { return $layer.CreateEllipse($x,$y,$x+$w,$y-$h) }
    return $layer.CreateRectangle($x,$y,$x+$w,$y-$h)
}

function Add-Frame($layer,$item,$scheme,$asset,[double]$left,[double]$top,[double]$sx,[double]$sy) {
    $x = $left+$item.x*$sx
    $y = $top-$item.y*$sy
    $w = $item.w*$sx
    $h = $item.h*$sy
    $shape = switch ($item.mask) {
        'ellipse' { $layer.CreateEllipse($x,$y,$x+$w,$y-$h) }
        'diag' { New-Path $layer @(@(15,0),@(100,0),@(85,100),@(0,100)) $true $x $y ($w/100) ($h/100) }
        default { $layer.CreateRectangle($x,$y,$x+$w,$y-$h) }
    }
    Set-Style $shape $scheme 'light' '' 0
    $shape.Name = $item.key
    if ($asset) {
        $doc.ClearSelection()
        $layer.Activate()
        $importOptions = $app.CreateStructImportOptions()
        $layer.Import([string]$asset.path,0,$importOptions)
        $imported = $doc.SelectionRange
        if ($imported.Count -ne 1) { throw "Image import produced $($imported.Count) objects: $($asset.path)" }
        $picture = $imported.Item(1)
        $fit = [Math]::Max($w/$picture.SizeWidth,$h/$picture.SizeHeight)
        $pw = $picture.SizeWidth*$fit
        $ph = $picture.SizeHeight*$fit
        $picture.SetSize($pw,$ph)
        $picture.SetPositionEx(3,($x-($pw-$w)*$asset.crop[0]),($y+($ph-$h)*$asset.crop[1]))
        $picture.Name = "$($item.key) image"
        $picture.AddToPowerClip($shape,0)
        return
    }
    $art = $app.CreateShapeRange()
    foreach ($part in (Get-Value $library.frameStyles ([string]$item.style))) {
        $graphic = New-Geometry $layer $part $x $y ($w/100) ($h/100)
        Set-Style $graphic $scheme $part.fill $part.stroke ($part.sw*[Math]::Min($w,$h)/100)
        $art.Add($graphic)
    }
    $placeholder = $art.Group()
    $placeholder.Name = 'Replaceable vector artwork'
    $placeholder.AddToPowerClip($shape,0)
}

function Add-Guides($page,[double]$w,[double]$h,[double]$left,[double]$top,[int]$span) {
    $g = $page.CreateLayer('06 Guides - off for print')
    $g.Printable = $false
    $guideColor = $app.CreateCMYKColor(85,0,10,0)
    $trim = $g.CreateRectangle($left,$top,($left+$w),($top-$h))
    $trim.Name = 'Trim'
    $guideShapes = [Collections.Generic.List[object]]::new()
    $guideShapes.Add($trim)
    if ($bleed -gt 0) {
        $s = $g.CreateRectangle(($left-$bleed),($top+$bleed),($left+$w+$bleed),($top-$h-$bleed))
        $s.Name = "Bleed $bleed mm"
        $guideShapes.Add($s)
    }
    $margin=[Math]::Min($library.margin,$pageWidth/6)
    $cols = $library.columns
    $gap = $library.columnGap
    $columnWidth = ($pageWidth-2*$margin-($cols-1)*$gap)/$cols
    for ($side=0; $side -lt $span; $side++) {
        for ($col=0; $col -lt $cols; $col++) {
            $x = $left+$side*$pageWidth+$margin+$col*($columnWidth+$gap)
            $s = $g.CreateRectangle($x,($top-$margin),($x+$columnWidth),($top-$h+$margin))
            $guideShapes.Add($s)
        }
    }
    if ($span -eq 2) {
        foreach ($x in @($pageWidth,($pageWidth-$gutter),($pageWidth+$gutter))) {
            $s = $g.CreateLineSegment(($left+$x),$top,($left+$x),($top-$h))
            $s.Name = 'Gutter'
            $guideShapes.Add($s)
        }
    }
    foreach ($s in $guideShapes) {
        if ($null -ne $s.Fill) { $s.Fill.ApplyNoFill() }
        $s.Outline.Width = 0.16
        $s.Outline.Color.CopyAssign($guideColor)
    }
    $g.Visible = $false
}

function Write-Composition($page,$entry) {
    $component = $entry.component
    $sx = $pageWidth/210
    $sy = $pageHeight/297
    $width = $pageWidth*$component.span
    $page.Activate()
    $page.SetSize($width,$pageHeight)
    $page.Name = $entry.name
    $left = [double]$page.LeftX
    $top = [double]$page.TopY
    $scheme = Get-Value $library.palettes ($component.id.Substring(0,1))
    $metricScale = [Math]::Min($sx,$sy)
    $layerMap = @{}
    foreach ($layerName in $library.layers) { $layerMap[$layerName] = $page.CreateLayer($layerName) }
    foreach ($item in $component.objects) {
        $layer = $layerMap[$item.layer]
        if ($item.kind -eq 'frame') {
            Add-Frame $layer $item $scheme $entry.images[$item.key] $left $top $sx $sy
        } elseif ($item.kind -eq 'text') {
            $value = [string](Get-Value $entry.text $item.key $item.text)
            if (!$value) { continue }
            $x = $left+$item.x*$sx
            $y = $top-$item.y*$sy
            $shape = $layer.CreateParagraphText($x,$y,($x+$item.w*$sx),($y-$item.h*$sy),$value)
            $shape.Text.Story.Font = $fonts[$item.font]
            $shape.Text.Story.Size = [single]($item.pt*$metricScale)
            $shape.Text.Story.Bold = [int]($item.font -ne 'body')
            $shape.Name = $item.key
            Set-Style $shape $scheme $item.fill '' 0
        } else {
            if ($item.layer -eq $library.layers[0] -and $item.x -eq -3 -and $item.y -eq -3) {
                $shape = $layer.CreateRectangle(($left-$bleed),($top+$bleed),($left+$width+$bleed),($top-$pageHeight-$bleed))
            } else { $shape = New-Geometry $layer $item $left $top $sx $sy }
            Set-Style $shape $scheme $item.fill $item.stroke ($item.sw*$metricScale)
        }
    }
    Add-Guides $page $width $pageHeight $left $top $component.span
    $doc.ClearSelection()
}

function Test-CdrHeader([string]$path) {
    $stream = [IO.File]::OpenRead($path)
    try {
        $head = New-Object byte[] 12
        $bytes = $stream.Read($head,0,$head.Length)
        $magic = [Text.Encoding]::ASCII.GetString($head)
        if ($bytes -ne 12 -or (!(($head[0] -eq 80) -and ($head[1] -eq 75) -and ($head[2] -eq 3) -and ($head[3] -eq 4)) -and
            !($magic.StartsWith('RIFF') -and $magic.Substring(8,3) -eq 'CDR'))) {
            throw "CorelDRAW did not create a recognized CDR container: $path"
        }
    } finally { $stream.Dispose() }
}

function Save-Cdr([string]$fileName,$entries) {
    $file = Join-Path $runDir ($fileName+'.cdr')
    $doc = $app.CreateDocument()
    try {
        $doc.Unit = 3 # cdrMillimeter
        for ($index=0; $index -lt $entries.Count; $index++) {
            if ($index -gt 0) { $null = $doc.AddPages(1) }
            $page = $doc.Pages.Item($index+1)
            Write-Composition $page $entries[$index]
        }
        $doc.Pages.Item(1).Activate()
        $options = $app.CreateStructSaveAsOptions()
        $options.Filter = 1795 # cdrCDR
        $options.Version = 18   # cdrVersion18 (X8)
        $options.EmbedICCProfile = $true
        $options.EmbedVBAProject = $false
        $options.Overwrite = $false
        $doc.SaveAs($file,$options)
    } finally { $doc.Close() }
    Test-CdrHeader $file
    $reopened = $app.OpenDocument($file)
    try {
        $reopened.Unit = 3
        if ($reopened.Pages.Count -ne $entries.Count) { throw "Page count mismatch: $file" }
        for ($index=0; $index -lt $entries.Count; $index++) {
            $pg = $reopened.Pages.Item($index+1)
            $wantedWidth = $pageWidth*$entries[$index].component.span
            if ([Math]::Abs($pg.SizeWidth-$wantedWidth) -gt 0.1 -or
                [Math]::Abs($pg.SizeHeight-$pageHeight) -gt 0.1 -or
                $pg.Layers.Item('04 Editable text').Shapes.Count -eq 0) {
                throw "Failed size or text-layer verification: $file page $($index+1)."
            }
        }
    } finally { $reopened.Close() }
    Write-Output "$fileName.cdr  |  $($entries.Count) composition(s) reopened"
}

if (!$OutputRoot) {
    $OutputRoot = Join-Path (Split-Path -Parent $PSScriptRoot) 'Generated'
}
$root = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputRoot)
$runName = 'CDR-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,6)
$runDir = Join-Path $root $runName
$app = New-Object -ComObject $ProgId
$version = $app.Version
$versionMatch = [regex]::Match([string]$version,'\d+\.')
if (!$versionMatch.Success -or [int]($versionMatch.Value.TrimEnd('.')) -lt 18) {
    throw "CorelDRAW X8 or newer is required. Connected: $version"
}
# X8 requires an initialized workspace window for CreateDocument in some sessions.
$app.Visible = $true
New-Item -Path $runDir -ItemType Directory -Force | Out-Null
Write-Output "CorelDRAW $version / $ProgId"
if ($Mode -in 'Files','Both') {
    foreach ($entry in $ready) { Save-Cdr $entry.fileName @($entry) }
}
if ($Mode -in 'Book','Both') {
    Save-Cdr 'Brochure-Book' @($ready.ToArray())
}
Write-Output "Verified output: $runDir"
