using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace backend.Migrations;

/// <inheritdoc />
public partial class _20261224093910_AddPlaceSubmissionIsNewListing : Migration
{
    /// <inheritdoc />
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.AddColumn<bool>(
            name: "IsNewListing",
            table: "PlaceSubmissions",
            type: "bit",
            nullable: false,
            defaultValue: false);

        migrationBuilder.Sql(
            """
            UPDATE [PlaceSubmissions]
            SET [IsNewListing] = 1
            WHERE [PlaceId] IS NULL;

            UPDATE ps
            SET ps.[IsNewListing] = 1
            FROM [PlaceSubmissions] AS ps
            INNER JOIN [Places] AS p ON p.[Id] = ps.[PlaceId]
            WHERE ps.[Status] = 'APPROVED'
              AND p.[CreatedAt] = ps.[ReviewedAt];
            """);
    }

    /// <inheritdoc />
    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropColumn(
            name: "IsNewListing",
            table: "PlaceSubmissions");
    }
}
