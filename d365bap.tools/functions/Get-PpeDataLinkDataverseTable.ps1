<#
    .SYNOPSIS
        Get linkable Dataverse tables for a Power Platform environment.

    .DESCRIPTION
        Reads table metadata from the Dataverse EntityDefinitions endpoint and returns one row per table with logical and collection names.

    .PARAMETER EnvironmentId
        Environment name, environment GUID (PPAC), or LCS environment ID.

    .PARAMETER Name
        Filter on logical or collection name.

        Default: *

    .PARAMETER AsExcelOutput
        Exports the retrieved tables to an Excel workbook.

    .EXAMPLE
        PS C:\> Get-PpeDataLinkDataverseTable -EnvironmentId "ContosoEnv"

        Lists every Dataverse table in the environment.
        It uses -EnvironmentId to select the "ContosoEnv" environment.

    .EXAMPLE
        PS C:\> Get-PpeDataLinkDataverseTable -EnvironmentId "ContosoEnv" -Name "systemuser"

        Finds one Dataverse table by exact name.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -Name "systemuser" to match one table.

    .EXAMPLE
        PS C:\> Get-PpeDataLinkDataverseTable -EnvironmentId "ContosoEnv" -Name "msdyn_*"

        Finds Dataverse tables with a wildcard filter.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -Name "msdyn_*" to match many tables.

    .EXAMPLE
        PS C:\> Get-PpeDataLinkDataverseTable -EnvironmentId "ContosoEnv" -AsExcelOutput

        Exports every Dataverse table to an Excel workbook.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -AsExcelOutput to write the rows to a workbook.

    .NOTES
        Author: Mötz Jensen (@Splaxi)
#>
function Get-PpeDataLinkDataverseTable {
	[CmdletBinding()]
	[OutputType('D365Bap.Tools.PpeDataLinkDataverseTable[]')]
	param (
		[Parameter(Mandatory = $true)]
		[ValidateNotNullOrEmpty()]
		[string] $EnvironmentId,

		[SupportsWildcards()]
		[string] $Name = "*",

		[switch] $AsExcelOutput
	)

	begin {
		$envObj = Get-Environment -EnvironmentId $EnvironmentId |
		Select-Object -First 1

		$baseUri = $envObj.PpacEnvUri.TrimEnd('/')

		$objSecureToken = Get-BapAccessToken -ResourceUrl $baseUri
		$tokenWebApiValue = ConvertFrom-SecureString -AsPlainText `
			-SecureString $objSecureToken

		$hashHeadersWebApi = @{
			"Authorization" = "Bearer $($tokenWebApiValue)"
		}
	}

	process {
		if (Test-PSFFunctionInterrupt) { return }

		$localUri = $baseUri + '/api/data/v9.2/EntityDefinitions'

		$colTablesRaw = [System.Collections.Generic.List[object]]::new()
		$nextUri = $localUri

		do {
			$tmpPage = Invoke-RestMethod -Method Get `
				-Uri $nextUri `
				-Headers $hashHeadersWebApi 4> $null

			$colTablesRaw.AddRange(@($tmpPage.value))
			$nextUri = $tmpPage.'@odata.nextLink'
		} while (-not [string]::IsNullOrEmpty($nextUri))

		$colResult = @(
			$colTablesRaw |
			Where-Object {
				(@($_.LogicalName, $_.EntitySetName) -like $Name)
			} | Sort-Object -Property 'LogicalName' |
			Select-PSFObject -TypeName "D365Bap.Tools.PpeDataLinkDataverseTable" `
				-ExcludeProperty "@odata.etag", "MetadataId" `
				-Property "LogicalName as EntityName",
			"LogicalName as Name",
			"EntitySetName as CollectionName",
			*
		)

		if ($AsExcelOutput) {
			$colResult |
			Export-Excel -WorksheetName "Get-PpeDataLinkDataverseTable"
			return
		}

		$colResult
	}

	end {

	}
}
