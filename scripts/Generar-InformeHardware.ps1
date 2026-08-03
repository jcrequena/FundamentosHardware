<#
.SYNOPSIS
    Script de auditoría de hardware para Windows (ASIR - Fundamentos de Hardware).
.DESCRIPTION
    Genera un informe detallado en formato HTML con los dispositivos PCI/PCIe,
    controladores USB y la asignación de líneas de interrupción (IRQ).
#>

# Configuración de salida
$RutaInforme = "$PSScriptRoot\Informe_Hardware.html"
if (-not $PSScriptRoot) { $RutaInforme = "C:\Informe_Hardware.html" }

Write-Host "Obteniendo datos del sistema informático..." -ForegroundColor Cyan

# 1. Obtención de datos del sistema
$InfoSistema = Get-CimInstance Win32_ComputerSystem
$InfoOS = Get-CimInstance Win32_OperatingSystem

# 2. Obtención de Dispositivos PCI / PCIe
Write-Host "Auditando bus PCI/PCIe..." -ForegroundColor Yellow
$DispositivosPCI = Get-CimInstance Win32_PnPEntity | 
    Where-Object { $_.DeviceID -like "*PCI*" -and $_.Name -ne $null } | 
    Select-Object Name, Service, Status, DeviceID |
    Sort-Object Name

# 3. Obtención de Controladores y Dispositivos USB
Write-Host "Auditando bus USB..." -ForegroundColor Yellow
$DispositivosUSB = Get-CimInstance Win32_PnPEntity | 
    Where-Object { $_.DeviceID -like "*USB*" -and $_.Name -ne $null } | 
    Select-Object Name, Service, Status, DeviceID |
    Sort-Object Name

# 4. Obtención de Recursos de Interrupción (IRQ)
Write-Host "Auditando asignación de IRQs..." -ForegroundColor Yellow
$IRQs = Get-CimInstance Win32_IRQResource | 
    Select-Object @{Name="Línea IRQ"; Expression={$_.Name}}, 
                  @{Name="Estado"; Expression={$_.Availability}}, 
                  @{Name="Tipo de Disparo"; Expression={$_.TriggerType}} |
    Sort-Object "Línea IRQ"

# 5. Generación del HTML
Write-Host "Generando informe HTML en: $RutaInforme" -ForegroundColor Green

$HTMLHeader = @"
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <title>Informe de Auditoría de Hardware - $env:COMPUTERNAME</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 20px;
            background-color: #f4f6f9;
            color: #333;
        }
        h1 {
            color: #1a365d;
            border-bottom: 2px solid #2b6cb0;
            padding-bottom: 10px;
        }
        h2 {
            color: #2c5282;
            margin-top: 30px;
        }
        .summary-card {
            background-color: #ffffff;
            border-left: 4px solid #3182ce;
            padding: 15px;
            margin-bottom: 20px;
            box-shadow: 0 1px 3px rgba(0,0,0,0.1);
        }
        table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 10px;
            background-color: #ffffff;
            box-shadow: 0 1px 3px rgba(0,0,0,0.1);
        }
        th, td {
            padding: 10px 12px;
            text-align: left;
            border-bottom: 1px solid #e2e8f0;
            font-size: 14px;
        }
        th {
            background-color: #2b6cb0;
            color: #ffffff;
            font-weight: bold;
        }
        tr:hover {
            background-color: #edf2f7;
        }
        .status-ok {
            color: #2f855a;
            font-weight: bold;
        }
        .status-error {
            color: #c53030;
            font-weight: bold;
        }
        .device-id {
            font-family: Consolas, monospace;
            font-size: 12px;
            color: #4a5568;
        }
    </style>
</head>
<body>
    <h1>Informe de Auditoría de Hardware</h1>
    <div class="summary-card">
        <p><strong>Equipo:</strong> $env:COMPUTERNAME</p>
        <p><strong>Fabricante y Modelo:</strong> $($InfoSistema.Manufacturer) - $($InfoSistema.Model)</p>
        <p><strong>Sistema Operativo:</strong> $($InfoOS.Caption) ($($InfoOS.OSArchitecture))</p>
        <p><strong>Fecha de informe:</strong> $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')</p>
    </div>
"@

# Generar tablas HTML desde las colecciones de objetos
$HTML_PCI = $DispositivosPCI | ConvertTo-Html -Fragment -Property Name, Service, Status, DeviceID
$HTML_USB = $DispositivosUSB | ConvertTo-Html -Fragment -Property Name, Service, Status, DeviceID
$HTML_IRQ = $IRQs | ConvertTo-Html -Fragment

# Reemplazar etiquetas genéricas para formatear estilos
$HTML_PCI = $HTML_PCI -replace '<td>OK</td>', '<td class="status-ok">OK</td>'
$HTML_PCI = $HTML_PCI -replace '<td>(.*PCI.*)</td>', '<td class="device-id">$1</td>'

$HTML_USB = $HTML_USB -replace '<td>OK</td>', '<td class="status-ok">OK</td>'
$HTML_USB = $HTML_USB -replace '<td>(.*USB.*)</td>', '<td class="device-id">$1</td>'

$HTMLFooter = @"
    <h2>1. Dispositivos en Bus PCI / PCIe ($($DispositivosPCI.Count))</h2>
    $HTML_PCI

    <h2>2. Controladores y Dispositivos USB ($($DispositivosUSB.Count))</h2>
    $HTML_USB

    <h2>3. Asignación de Recursos e Interrupciones (IRQ) ($($IRQs.Count))</h2>
    $HTML_IRQ

</body>
</html>
"@

# Unir todo el documento y guardarlo
$DocumentoFinal = $HTMLHeader + $HTMLFooter
$DocumentoFinal | Out-File -FilePath $RutaInforme -Encoding utf8

Write-Host "¡Informe generado con éxito!" -ForegroundColor Green
Write-Host "Ubicación: $RutaInforme" -ForegroundColor White

# Abrir el informe automáticamente en el navegador predeterminado
Invoke-Item $RutaInforme
