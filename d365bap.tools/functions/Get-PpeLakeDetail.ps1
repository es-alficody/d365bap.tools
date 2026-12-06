<#
    .SYNOPSIS
        Get lake detail for a Power Platform environment.

    .DESCRIPTION
        Calls the island lake service and returns lake and lakehouse info. Empty on environments without a lake.

    .PARAMETER EnvironmentId
        Environment name, environment GUID (PPAC), or LCS environment ID.

    .PARAMETER IncludeLakehouse
        Requests lakehouse info from the lake service.

    .EXAMPLE
        PS C:\> Get-PpeLakeDetail -EnvironmentId "ContosoEnv"

        Shows lake detail for the environment.
        It uses -EnvironmentId to select the "ContosoEnv" environment.

    .EXAMPLE
        PS C:\> Get-PpeLakeDetail -EnvironmentId "ContosoEnv" -IncludeLakehouse

        Shows lake detail with lakehouse info.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -IncludeLakehouse to request lakehouse info.

    .NOTES
        Author: Mötz Jensen (@Splaxi)
#>
function Get-PpeLakeDetail {
	[CmdletBinding()]
	[OutputType([PSCustomObject])]
	param (
		[Parameter(Mandatory = $true)]
		[ValidateNotNullOrEmpty()]
		[string] $EnvironmentId,

		[switch] $IncludeLakehouse
	)

	begin {
		$envObj = Get-Environment -EnvironmentId $EnvironmentId |
		Select-Object -First 1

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

		if ($IncludeLakehouse) {
			$fetchValue = 'true'
		}
		else {
			$fetchValue = 'false'
		}

		$localUri = '{0}/environment/{1}/lakedetails?fetchLakehouseInfo={2}' `
			-f $athenaBase, `
			$ppacId, `
			$fetchValue

		$res = Invoke-RestMethod -Method Get `
			-Uri $localUri `
			-Headers $hashHeadersAthena 4> $null

		$res
	}

	end {

	}
}
