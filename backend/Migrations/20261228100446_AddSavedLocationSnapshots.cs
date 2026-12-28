using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace backend.Migrations;

/// <inheritdoc />
public partial class _20261228100446_AddSavedLocationSnapshots : Migration
{
    /// <inheritdoc />
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropPrimaryKey(
            name: "PK_UserHistories",
            table: "UserHistories");

        migrationBuilder.DropPrimaryKey(
            name: "PK_UserFavorites",
            table: "UserFavorites");

        migrationBuilder.AlterColumn<long>(
            name: "PlaceId",
            table: "UserHistories",
            type: "bigint",
            nullable: true,
            oldClrType: typeof(long),
            oldType: "bigint");

        migrationBuilder.AddColumn<long>(
            name: "Id",
            table: "UserHistories",
            type: "bigint",
            nullable: false,
            defaultValue: 0L)
            .Annotation("SqlServer:Identity", "1, 1");

        migrationBuilder.AddColumn<string>(
            name: "Address",
            table: "UserHistories",
            type: "nvarchar(255)",
            maxLength: 255,
            nullable: true);

        migrationBuilder.AddColumn<decimal>(
            name: "Latitude",
            table: "UserHistories",
            type: "decimal(9,6)",
            nullable: true);

        migrationBuilder.AddColumn<decimal>(
            name: "Longitude",
            table: "UserHistories",
            type: "decimal(9,6)",
            nullable: true);

        migrationBuilder.AddColumn<string>(
            name: "MapboxId",
            table: "UserHistories",
            type: "nvarchar(255)",
            maxLength: 255,
            nullable: true,
            collation: "Latin1_General_100_CS_AS");

        migrationBuilder.AddColumn<string>(
            name: "Name",
            table: "UserHistories",
            type: "nvarchar(100)",
            maxLength: 100,
            nullable: true);

        migrationBuilder.AlterColumn<long>(
            name: "PlaceId",
            table: "UserFavorites",
            type: "bigint",
            nullable: true,
            oldClrType: typeof(long),
            oldType: "bigint");

        migrationBuilder.AddColumn<long>(
            name: "Id",
            table: "UserFavorites",
            type: "bigint",
            nullable: false,
            defaultValue: 0L)
            .Annotation("SqlServer:Identity", "1, 1");

        migrationBuilder.AddColumn<string>(
            name: "Address",
            table: "UserFavorites",
            type: "nvarchar(255)",
            maxLength: 255,
            nullable: true);

        migrationBuilder.AddColumn<decimal>(
            name: "Latitude",
            table: "UserFavorites",
            type: "decimal(9,6)",
            nullable: true);

        migrationBuilder.AddColumn<decimal>(
            name: "Longitude",
            table: "UserFavorites",
            type: "decimal(9,6)",
            nullable: true);

        migrationBuilder.AddColumn<string>(
            name: "MapboxId",
            table: "UserFavorites",
            type: "nvarchar(255)",
            maxLength: 255,
            nullable: true,
            collation: "Latin1_General_100_CS_AS");

        migrationBuilder.AddColumn<string>(
            name: "Name",
            table: "UserFavorites",
            type: "nvarchar(100)",
            maxLength: 100,
            nullable: true);

        migrationBuilder.AddPrimaryKey(
            name: "PK_UserHistories",
            table: "UserHistories",
            column: "Id");

        migrationBuilder.AddPrimaryKey(
            name: "PK_UserFavorites",
            table: "UserFavorites",
            column: "Id");

        migrationBuilder.CreateIndex(
            name: "UX_UserHistories_User_Mapbox",
            table: "UserHistories",
            columns: new[] { "UserId", "MapboxId" },
            unique: true,
            filter: "[MapboxId] IS NOT NULL");

        migrationBuilder.CreateIndex(
            name: "UX_UserHistories_User_Place",
            table: "UserHistories",
            columns: new[] { "UserId", "PlaceId" },
            unique: true,
            filter: "[PlaceId] IS NOT NULL");

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserHistories_Latitude",
            table: "UserHistories",
            sql: "[Latitude] IS NULL OR ([Latitude] BETWEEN -90 AND 90)");

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserHistories_LocationTarget",
            table: "UserHistories",
            sql: "([PlaceId] IS NOT NULL AND [MapboxId] IS NULL) OR ([PlaceId] IS NULL AND [MapboxId] IS NOT NULL AND LEN(LTRIM(RTRIM([MapboxId]))) > 0)");

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserHistories_Longitude",
            table: "UserHistories",
            sql: "[Longitude] IS NULL OR ([Longitude] BETWEEN -180 AND 180)");

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserHistories_Snapshot",
            table: "UserHistories",
            sql: "([PlaceId] IS NOT NULL AND [Name] IS NULL AND [Address] IS NULL AND [Latitude] IS NULL AND [Longitude] IS NULL) OR ([PlaceId] IS NULL AND [Name] IS NOT NULL AND LEN(LTRIM(RTRIM([Name]))) > 0 AND [Latitude] IS NOT NULL AND [Longitude] IS NOT NULL)");

        migrationBuilder.CreateIndex(
            name: "UX_UserFavorites_User_Mapbox",
            table: "UserFavorites",
            columns: new[] { "UserId", "MapboxId" },
            unique: true,
            filter: "[MapboxId] IS NOT NULL");

        migrationBuilder.CreateIndex(
            name: "UX_UserFavorites_User_Place",
            table: "UserFavorites",
            columns: new[] { "UserId", "PlaceId" },
            unique: true,
            filter: "[PlaceId] IS NOT NULL");

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserFavorites_Latitude",
            table: "UserFavorites",
            sql: "[Latitude] IS NULL OR ([Latitude] BETWEEN -90 AND 90)");

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserFavorites_LocationTarget",
            table: "UserFavorites",
            sql: "([PlaceId] IS NOT NULL AND [MapboxId] IS NULL) OR ([PlaceId] IS NULL AND [MapboxId] IS NOT NULL AND LEN(LTRIM(RTRIM([MapboxId]))) > 0)");

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserFavorites_Longitude",
            table: "UserFavorites",
            sql: "[Longitude] IS NULL OR ([Longitude] BETWEEN -180 AND 180)");

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserFavorites_Snapshot",
            table: "UserFavorites",
            sql: "([PlaceId] IS NOT NULL AND [Name] IS NULL AND [Address] IS NULL AND [Latitude] IS NULL AND [Longitude] IS NULL) OR ([PlaceId] IS NULL AND [Name] IS NOT NULL AND LEN(LTRIM(RTRIM([Name]))) > 0 AND [Latitude] IS NOT NULL AND [Longitude] IS NOT NULL)");
    }

    /// <inheritdoc />
    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql(
            """
            IF EXISTS (SELECT 1 FROM [UserFavorites] WHERE [MapboxId] IS NOT NULL)
              OR EXISTS (SELECT 1 FROM [UserHistories] WHERE [MapboxId] IS NOT NULL)
            BEGIN
              THROW 50000, 'Cannot roll back AddSavedLocationSnapshots while Mapbox favorites or history rows exist.', 1;
            END
            """);

        migrationBuilder.DropPrimaryKey(
            name: "PK_UserHistories",
            table: "UserHistories");

        migrationBuilder.DropIndex(
            name: "UX_UserHistories_User_Mapbox",
            table: "UserHistories");

        migrationBuilder.DropIndex(
            name: "UX_UserHistories_User_Place",
            table: "UserHistories");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserHistories_Latitude",
            table: "UserHistories");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserHistories_LocationTarget",
            table: "UserHistories");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserHistories_Longitude",
            table: "UserHistories");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserHistories_Snapshot",
            table: "UserHistories");

        migrationBuilder.DropPrimaryKey(
            name: "PK_UserFavorites",
            table: "UserFavorites");

        migrationBuilder.DropIndex(
            name: "UX_UserFavorites_User_Mapbox",
            table: "UserFavorites");

        migrationBuilder.DropIndex(
            name: "UX_UserFavorites_User_Place",
            table: "UserFavorites");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserFavorites_Latitude",
            table: "UserFavorites");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserFavorites_LocationTarget",
            table: "UserFavorites");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserFavorites_Longitude",
            table: "UserFavorites");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserFavorites_Snapshot",
            table: "UserFavorites");

        migrationBuilder.DropColumn(
            name: "Id",
            table: "UserHistories");

        migrationBuilder.DropColumn(
            name: "Address",
            table: "UserHistories");

        migrationBuilder.DropColumn(
            name: "Latitude",
            table: "UserHistories");

        migrationBuilder.DropColumn(
            name: "Longitude",
            table: "UserHistories");

        migrationBuilder.DropColumn(
            name: "MapboxId",
            table: "UserHistories");

        migrationBuilder.DropColumn(
            name: "Name",
            table: "UserHistories");

        migrationBuilder.DropColumn(
            name: "Id",
            table: "UserFavorites");

        migrationBuilder.DropColumn(
            name: "Address",
            table: "UserFavorites");

        migrationBuilder.DropColumn(
            name: "Latitude",
            table: "UserFavorites");

        migrationBuilder.DropColumn(
            name: "Longitude",
            table: "UserFavorites");

        migrationBuilder.DropColumn(
            name: "MapboxId",
            table: "UserFavorites");

        migrationBuilder.DropColumn(
            name: "Name",
            table: "UserFavorites");

        migrationBuilder.AlterColumn<long>(
            name: "PlaceId",
            table: "UserHistories",
            type: "bigint",
            nullable: false,
            defaultValue: 0L,
            oldClrType: typeof(long),
            oldType: "bigint",
            oldNullable: true);

        migrationBuilder.AlterColumn<long>(
            name: "PlaceId",
            table: "UserFavorites",
            type: "bigint",
            nullable: false,
            defaultValue: 0L,
            oldClrType: typeof(long),
            oldType: "bigint",
            oldNullable: true);

        migrationBuilder.AddPrimaryKey(
            name: "PK_UserHistories",
            table: "UserHistories",
            columns: new[] { "UserId", "PlaceId" });

        migrationBuilder.AddPrimaryKey(
            name: "PK_UserFavorites",
            table: "UserFavorites",
            columns: new[] { "UserId", "PlaceId" });
    }
}
