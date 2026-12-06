<#
    .SYNOPSIS
        Get finance and operations tables for a Power Platform environment.

    .DESCRIPTION
        Lists finance and operations tables from the island table service. Empty on environments without finance tables.

    .PARAMETER EnvironmentId
        Environment name, environment GUID (PPAC), or LCS environment ID.

    .PARAMETER Name
        Filter on finance table name.

        Default: *

    .PARAMETER IncludeSelected
        Includes already selected finance tables.

    .PARAMETER AsExcelOutput
        Exports the retrieved tables to an Excel workbook.

    .EXAMPLE
        PS C:\> Get-PpeLinkDataFinOpsTable -EnvironmentId "ContosoEnv"

        Lists every finance table in the environment.
        It uses -EnvironmentId to select the "ContosoEnv" environment.

    .EXAMPLE
        PS C:\> Get-PpeLinkDataFinOpsTable -EnvironmentId "ContosoEnv" -Name "Cust*"

        Finds finance tables with a wildcard filter.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -Name "Cust*" to match many tables.

    .EXAMPLE
        PS C:\> Get-PpeLinkDataFinOpsTable -EnvironmentId "ContosoEnv" -IncludeSelected

        Lists finance tables with selected tables included.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -IncludeSelected to include selected tables.

    .EXAMPLE
        PS C:\> Get-PpeLinkDataFinOpsTable -EnvironmentId "ContosoEnv" -AsExcelOutput

        Exports every finance table to an Excel workbook.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -AsExcelOutput to write the rows to a workbook.

    .NOTES
        Author: Mötz Jensen (@Splaxi)
#>
function Get-PpeLinkDataFinOpsTable {
	[CmdletBinding()]
	[OutputType([PSCustomObject[]])]
	param (
		[Parameter(Mandatory = $true)]
		[ValidateNotNullOrEmpty()]
		[string] $EnvironmentId,

		[SupportsWildcards()]
		[string] $Name = "*",

		[switch] $IncludeSelected,

		[switch] $AsExcelOutput
	)

	begin {
		$envObj = Get-Environment -EnvironmentId $EnvironmentId |
		Select-Object -First 1

		$orgUrl = $envObj.PpacEnvUri.TrimEnd('/')

		$ppacId = "$($envObj.PpacEnvId)"

		if ([string]::IsNullOrEmpty($ppacId)) {
			$ppacId = "$($envObj.EnvId)"
		}

		$island = "$($envObj.PpacClusterIsland)".Trim().TrimEnd('/')

		if ($island -like '*.powerapps.com') {
			$island = $island -replace '\.powerapps\.com$', ''
		}

		if ($island -like 'eu-il*') {
			$island = 'weu-' + $island.Substring(3)
		}

		$athenaBase = 'https://athenawebservice.{0}.powerapps.com' `
			-f $island

		$objSecureToken = Get-BapAccessToken -Bap
		$tokenAthenaValue = ConvertFrom-SecureString -AsPlainText `
			-SecureString $objSecureToken

		$hashHeadersAthena = @{
			"Authorization" = "Bearer $($tokenAthenaValue)"
			"Accept"        = "application/json"
		}
	}

	process {
		if (Test-PSFFunctionInterrupt) { return }

		if ($IncludeSelected) {
			$selectedValue = 'true'
		}
		else {
			$selectedValue = 'false'
		}

		$escapedOrgUrl = [uri]::EscapeDataString($orgUrl + '/')

		$localUri = '{0}/fnoTables?organizationUrl={1}&retrieveComoSelectedFnOTables={2}' `
			-f $athenaBase, `
			$escapedOrgUrl, `
			$selectedValue

		$resRaw = Invoke-RestMethod -Method Get `
			-Uri $localUri `
			-Headers $hashHeadersAthena 4> $null

		$colRaw = @()

		if (-not ($null -eq $resRaw)) {
			if (-not ($null -eq $resRaw.value)) {
				$colRaw = @($resRaw.value)
			}
			elseif (-not ($null -eq $resRaw.tables)) {
				$colRaw = @($resRaw.tables)
			}
			elseif ($resRaw -is [array]) {
				$colRaw = @($resRaw)
			}
			else {
				$colRaw = @($resRaw)
			}
		}

		$colResult = @(
			$colRaw |
			Where-Object {
				(-not $PSBoundParameters.ContainsKey('Name')) `
					-or ((@($_.name, $_.tableName, $_.displayName) -like $Name))
			} | Sort-Object -Property 'name'
		)

		if ($AsExcelOutput) {
			$colResult |
			Export-Excel -WorksheetName "Get-PpeLinkDataFinOpsTable"
			return
		}

		$colResult
	}

	end {

	}
}
