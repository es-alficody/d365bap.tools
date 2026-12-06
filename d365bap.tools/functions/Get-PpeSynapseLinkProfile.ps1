<#
    .SYNOPSIS
        Get Synapse Link profiles from a Dataverse environment.

    .DESCRIPTION
        Reads synapselinkprofiles and joins lake folder data. Each row shows profile state and lake mapping.

    .PARAMETER EnvironmentId
        Environment name, environment GUID (PPAC), or LCS environment ID.

    .PARAMETER Name
        Filter on profile name or unique name.

        Default: *

    .PARAMETER AsExcelOutput
        Exports the retrieved profiles to an Excel workbook.

    .EXAMPLE
        PS C:\> Get-PpeSynapseLinkProfile -EnvironmentId "ContosoEnv"

        Lists every Synapse Link profile in the environment.
        It uses -EnvironmentId to select the "ContosoEnv" environment.

    .EXAMPLE
        PS C:\> Get-PpeSynapseLinkProfile -EnvironmentId "ContosoEnv" -Name "cds_*"

        Finds profiles with a wildcard filter.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -Name "cds_*" to match many profiles.

    .EXAMPLE
        PS C:\> Get-PpeSynapseLinkProfile -EnvironmentId "ContosoEnv" -AsExcelOutput

        Exports every profile to an Excel workbook.
        It uses -EnvironmentId to select the "ContosoEnv" environment.
        It uses -AsExcelOutput to write the rows to a workbook.

    .NOTES
        Author: Mötz Jensen (@Splaxi)
#>
function Get-PpeSynapseLinkProfile {
	[CmdletBinding()]
	[OutputType('D365Bap.Tools.PpeSynapseLinkProfile[]')]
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

		$localUri = $baseUri + '/api/data/v9.2/synapselinkprofiles'

		$colProfilesRaw = [System.Collections.Generic.List[object]]::new()
		$nextUri = $localUri

		do {
			$tmpPage = Invoke-RestMethod -Method Get `
				-Uri $nextUri `
				-Headers $hashHeadersWebApi 4> $null

			$colProfilesRaw.AddRange(@($tmpPage.value))
			$nextUri = $tmpPage.'@odata.nextLink'
		} while (-not [string]::IsNullOrEmpty($nextUri))

		$colProfiles = @(
			$colProfilesRaw |
			Where-Object {
				(@($_.name, $_.uniquename) -like $Name)
			} | Sort-Object -Property 'name'
		)

		$hashFolderById = @{}

		if ($colProfiles.Count -gt 0) {
			$folderUri = $baseUri + '/api/data/v9.2/datalakefolders'

			$colFoldersRaw = Invoke-RestMethod -Method Get `
				-Uri $folderUri `
				-Headers $hashHeadersWebApi 4> $null |
			Select-Object -ExpandProperty value

			foreach ($itemFolder in @($colFoldersRaw)) {
				$hashFolderById["$($itemFolder.datalakefolderid)"] = $itemFolder
			}
		}

		$colResult = @(
			$colProfiles |
			Select-PSFObject -TypeName "D365Bap.Tools.PpeSynapseLinkProfile" `
				-ExcludeProperty "name", "uniquename", "profilestate", "profiletype", "createdon", "modifiedon", "activationtime", "profileversion", "destinationsyncstate", "extendedproperties" `
				-Property "name as Name",
			"uniquename as UniqueName",
			"synapselinkprofileid as ProfileId",
			"profilestate as ProfileState",
			"profiletype as ProfileType",
			"_datalakefolder_value as LakeFolderId",
			@{ Name = "LakeUniqueName"; Expression = { "$($hashFolderById["$($_._datalakefolder_value)"].datalakefolder_uniquename)" } },
			@{ Name = "LakeName"; Expression = { "$($hashFolderById["$($_._datalakefolder_value)"].name)" } },
			"statecode as State",
			"statuscode as Status",
			"createdon as CreatedOn",
			"modifiedon as ModifiedOn",
			"activationtime as ActivationTime",
			"profileversion as ProfileVersion",
			"destinationsyncstate as DestinationSyncState",
			"extendedproperties as ExtendedProperties",
			*
		)

		if ($AsExcelOutput) {
			$colResult |
			Export-Excel -WorksheetName "Get-PpeSynapseLinkProfile"
			return
		}

		$colResult
	}

	end {

	}
}
