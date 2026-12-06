<#
    .SYNOPSIS
        Get Synapse Link tables from a Dataverse environment.

    .DESCRIPTION
        Reads synapselinkprofileentities and returns one row per linked table with entity state flags.

    .PARAMETER EnvironmentId
        Environment name, environment GUID (PPAC), or LCS environment ID.

    .PARAMETER Name
        Filter on entity, profile entity, or unique name.

        Default: *

    .PARAMETER AsExcelOutput
        Exports the retrieved tables to an Excel workbook.

    .EXAMPLE
        PS C:\> Get-PpeSynapseLinkTable -EnvironmentId "ContosoEnv"

        Lists every linked table in the environment.
        It uses -EnvironmentId to select the "ContosoEnv" environment.

    .EXAMPLE
        PS C:\> Get-PpeSynapseLinkTable -EnvironmentId "ContosoEnv" -Name "systemuser"

        Finds one linked table by exact name.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -Name "systemuser" to match one table.

    .EXAMPLE
        PS C:\> Get-PpeSynapseLinkTable -EnvironmentId "ContosoEnv" -Name "msdyn_*"

        Finds linked tables with a wildcard filter.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -Name "msdyn_*" to match many tables.

    .EXAMPLE
        PS C:\> Get-PpeSynapseLinkTable -EnvironmentId "ContosoEnv" -AsExcelOutput

        Exports every linked table to an Excel workbook.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -AsExcelOutput to write the rows to a workbook.

    .NOTES
        Author: Mötz Jensen (@Splaxi)
#>
function Get-PpeSynapseLinkTable {
	[CmdletBinding()]
	[OutputType('D365Bap.Tools.PpeSynapseLinkTable[]')]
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

		$localUri = $baseUri + '/api/data/v9.2/synapselinkprofileentities'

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
				(@($_.entityname, $_.name, $_.uniquename) -like $Name)
			} | Sort-Object -Property 'entityname' |
			Select-PSFObject -TypeName "D365Bap.Tools.PpeSynapseLinkTable" `
				-ExcludeProperty "entityname", "name", "uniquename", "entitysource", "entitytype", "enabled", "generateparquet", "partitionstrategy", "createdon", "modifiedon", "extendedproperties" `
				-Property "entityname as EntityName",
			"name as Name",
			"uniquename as UniqueName",
			"synapselinkprofileentityid as TableId",
			"_profile_value as ProfileId",
			"entitysource as EntitySource",
			"entitytype as EntityType",
			"enabled as Enabled",
			"appendonlymode as AppendOnly",
			"generateparquet as GenerateParquet",
			"partitionstrategy as PartitionStrategy",
			"recordcountperblock as RecordsPerBlock",
			"statecode as State",
			"statuscode as Status",
			"createdon as CreatedOn",
			"modifiedon as ModifiedOn",
			"extendedproperties as ExtendedProperties",
			*
		)

		if ($AsExcelOutput) {
			$colResult |
			Export-Excel -WorksheetName "Get-PpeSynapseLinkTable"
			return
		}

		$colResult
	}

	end {

	}
}
