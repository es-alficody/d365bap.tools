<#
    .SYNOPSIS
        Get Synapse Link external tables from a Dataverse environment.

    .DESCRIPTION
        Reads synapselinkexternaltablestates with lake folder details. Each row shows table sync and lake mapping.

    .PARAMETER EnvironmentId
        Environment name, environment GUID (PPAC), or LCS environment ID.

    .PARAMETER Name
        Filter on table, entity, or state record name.

        Default: *

    .PARAMETER LakeName
        Filter on lake folder unique name.

        Default: *

    .PARAMETER AsExcelOutput
        Exports the retrieved external tables to an Excel workbook.

    .EXAMPLE
        PS C:\> Get-PpeSynapseExternalTable -EnvironmentId "ContosoEnv"

        Lists every external table in the environment.
        It uses -EnvironmentId to select the "ContosoEnv" environment.

    .EXAMPLE
        PS C:\> Get-PpeSynapseExternalTable -EnvironmentId "ContosoEnv" -LakeName "cds2_*"

        Finds external tables for one lake folder.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -LakeName "cds2_*" to match one lake folder.

    .EXAMPLE
        PS C:\> Get-PpeSynapseExternalTable -EnvironmentId "ContosoEnv" -Name "Cust*" -LakeName "cds2_*"

        Finds external tables with combined filters.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -Name "Cust*" to match many tables.
        It uses -LakeName "cds2_*" to match one lake folder.

    .EXAMPLE
        PS C:\> Get-PpeSynapseExternalTable -EnvironmentId "ContosoEnv" -AsExcelOutput

        Exports every external table to an Excel workbook.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -AsExcelOutput to write the rows to a workbook.

    .NOTES
        Author: Mötz Jensen (@Splaxi)
#>
function Get-PpeSynapseExternalTable {
	[CmdletBinding()]
	[OutputType('D365Bap.Tools.PpeSynapseExternalTable[]')]
	param (
		[Parameter(Mandatory = $true)]
		[ValidateNotNullOrEmpty()]
		[string] $EnvironmentId,

		[SupportsWildcards()]
		[string] $Name = "*",

		[SupportsWildcards()]
		[string] $LakeName = "*",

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

		$localUri = $baseUri + '/api/data/v9.2/synapselinkexternaltablestates?$expand=datalakefolder'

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
				(@($_.name, $_.entityname) -like $Name) `
					-and (@($_.datalakefolder.datalakefolder_uniquename, $_.datalakefoldername) -like $LakeName)
			} | Sort-Object -Property 'entityname' |
			Select-PSFObject -TypeName "D365Bap.Tools.PpeSynapseExternalTable" `
				-ExcludeProperty "entityname", "name", "tablestate", "tablestatev2", "trinostate", "lakehouseshortcutstate", "lastsynchronizedon", "recordcount", "sourcerecordcount", "createdon", "modifiedon" `
				-Property "entityname as EntityName",
			"name as Name",
			"synapselinkexternaltablestateid as TableStateId",
			@{ Name = "LakeUniqueName"; Expression = { "$($_.datalakefolder.datalakefolder_uniquename)" } },
			@{ Name = "LakeName"; Expression = { "$($_.datalakefolder.name)" } },
			"datalakefoldername as LakeFolderName",
			"synapsedatabasename as DatabaseName",
			"synapseworkspacename as WorkspaceName",
			"tablestate as TableState",
			"tablestatev2 as TableStateV2",
			"trinostate as TrinoState",
			"lakehouseshortcutstate as LakehouseShortcutState",
			"lastsynchronizedon as LastSynchronizedOn",
			"lastsyncstate as LastSyncState",
			"recordcount as RecordCount",
			"sourcerecordcount as SourceRecordCount",
			"statecode as State",
			"statuscode as Status",
			"createdon as CreatedOn",
			"modifiedon as ModifiedOn",
			*
		)

		if ($AsExcelOutput) {
			$colResult |
			Export-Excel -WorksheetName "Get-PpeSynapseExternalTable"
			return
		}

		$colResult
	}

	end {

	}
}
