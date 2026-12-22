using System;
using Microsoft.EntityFrameworkCore.Migrations;
using NetTopologySuite.Geometries;

#nullable disable

namespace backend.Migrations;

/// <inheritdoc />
public partial class _20261222123906_InitialCreate : Migration
{
    /// <inheritdoc />
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.CreateTable(
            name: "Categories",
            columns: table => new
            {
                Id = table.Column<int>(type: "int", nullable: false)
                    .Annotation("SqlServer:Identity", "1, 1"),
                Code = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: false),
                Name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                IconKey = table.Column<string>(type: "varchar(50)", unicode: false, maxLength: 50, nullable: true),
                SortOrder = table.Column<int>(type: "int", nullable: false, defaultValue: 0),
                IsActive = table.Column<bool>(type: "bit", nullable: false, defaultValue: true),
                CreatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                UpdatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                RowVersion = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_Categories", x => x.Id);
            });

        migrationBuilder.CreateTable(
            name: "Users",
            columns: table => new
            {
                Id = table.Column<long>(type: "bigint", nullable: false)
                    .Annotation("SqlServer:Identity", "1, 1"),
                PublicId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                Email = table.Column<string>(type: "nvarchar(254)", maxLength: 254, nullable: false),
                PasswordHash = table.Column<string>(type: "varchar(255)", unicode: false, maxLength: 255, nullable: false),
                Role = table.Column<string>(type: "nvarchar(20)", nullable: false, defaultValueSql: "'MEMBER'"),
                DeletedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: true),
                CreatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                UpdatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                RowVersion = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_Users", x => x.Id);
                table.CheckConstraint("CK_Users_Role", "[Role] IN ('MEMBER', 'ADMIN')");
            });

        migrationBuilder.CreateTable(
            name: "Places",
            columns: table => new
            {
                Id = table.Column<long>(type: "bigint", nullable: false)
                    .Annotation("SqlServer:Identity", "1, 1"),
                PublicId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                OwnerUserId = table.Column<long>(type: "bigint", nullable: true),
                CategoryId = table.Column<int>(type: "int", nullable: false),
                Name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                Latitude = table.Column<decimal>(type: "decimal(9,6)", nullable: false),
                Longitude = table.Column<decimal>(type: "decimal(9,6)", nullable: false),
                Geo = table.Column<Point>(type: "geography", nullable: false, computedColumnSql: "geography::Point([Latitude], [Longitude], 4326)", stored: true),
                LogoKey = table.Column<string>(type: "varchar(255)", unicode: false, maxLength: 255, nullable: true),
                Address = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                Phone = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: true),
                Email = table.Column<string>(type: "nvarchar(254)", maxLength: 254, nullable: true),
                DeletedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: true),
                CreatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                UpdatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                RowVersion = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_Places", x => x.Id);
                table.CheckConstraint("CK_Places_Latitude", "[Latitude] BETWEEN -90 AND 90");
                table.CheckConstraint("CK_Places_Longitude", "[Longitude] BETWEEN -180 AND 180");
                table.ForeignKey(
                    name: "FK_Places_Categories_CategoryId",
                    column: x => x.CategoryId,
                    principalTable: "Categories",
                    principalColumn: "Id");
                table.ForeignKey(
                    name: "FK_Places_Users_OwnerUserId",
                    column: x => x.OwnerUserId,
                    principalTable: "Users",
                    principalColumn: "Id");
            });

        migrationBuilder.CreateTable(
            name: "Profiles",
            columns: table => new
            {
                UserId = table.Column<long>(type: "bigint", nullable: false),
                FirstName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                MiddleName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                LastName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                Suffix = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                BirthDate = table.Column<DateOnly>(type: "date", nullable: true),
                Phone = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: true),
                Location = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                CreatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                UpdatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                RowVersion = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_Profiles", x => x.UserId);
                table.ForeignKey(
                    name: "FK_Profiles_Users_UserId",
                    column: x => x.UserId,
                    principalTable: "Users",
                    principalColumn: "Id",
                    onDelete: ReferentialAction.Cascade);
            });

        migrationBuilder.CreateTable(
            name: "PlaceSubmissions",
            columns: table => new
            {
                Id = table.Column<long>(type: "bigint", nullable: false)
                    .Annotation("SqlServer:Identity", "1, 1"),
                PublicId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                PlaceId = table.Column<long>(type: "bigint", nullable: true),
                SubmittedByUserId = table.Column<long>(type: "bigint", nullable: false),
                ReviewedByUserId = table.Column<long>(type: "bigint", nullable: true),
                CategoryId = table.Column<int>(type: "int", nullable: false),
                Name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                Latitude = table.Column<decimal>(type: "decimal(9,6)", nullable: false),
                Longitude = table.Column<decimal>(type: "decimal(9,6)", nullable: false),
                LogoKey = table.Column<string>(type: "varchar(255)", unicode: false, maxLength: 255, nullable: true),
                Address = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                Phone = table.Column<string>(type: "varchar(20)", unicode: false, maxLength: 20, nullable: true),
                Email = table.Column<string>(type: "nvarchar(254)", maxLength: 254, nullable: true),
                Status = table.Column<string>(type: "nvarchar(20)", nullable: false, defaultValueSql: "'PENDING'"),
                ReviewedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: true),
                RejectionReason = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: true),
                CreatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                UpdatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                RowVersion = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_PlaceSubmissions", x => x.Id);
                table.CheckConstraint("CK_PlaceSubmissions_Latitude", "[Latitude] BETWEEN -90 AND 90");
                table.CheckConstraint("CK_PlaceSubmissions_Longitude", "[Longitude] BETWEEN -180 AND 180");
                table.CheckConstraint("CK_PlaceSubmissions_ReviewState", "([Status] = 'PENDING' AND [ReviewedByUserId] IS NULL AND [ReviewedAt] IS NULL AND [RejectionReason] IS NULL) OR ([Status] = 'APPROVED' AND [ReviewedByUserId] IS NOT NULL AND [ReviewedAt] IS NOT NULL AND [RejectionReason] IS NULL) OR ([Status] = 'REJECTED' AND [ReviewedByUserId] IS NOT NULL AND [ReviewedAt] IS NOT NULL AND LEN(LTRIM(RTRIM([RejectionReason]))) > 0)");
                table.CheckConstraint("CK_PlaceSubmissions_Status", "[Status] IN ('PENDING', 'APPROVED', 'REJECTED')");
                table.ForeignKey(
                    name: "FK_PlaceSubmissions_Categories_CategoryId",
                    column: x => x.CategoryId,
                    principalTable: "Categories",
                    principalColumn: "Id");
                table.ForeignKey(
                    name: "FK_PlaceSubmissions_Places_PlaceId",
                    column: x => x.PlaceId,
                    principalTable: "Places",
                    principalColumn: "Id");
                table.ForeignKey(
                    name: "FK_PlaceSubmissions_Users_ReviewedByUserId",
                    column: x => x.ReviewedByUserId,
                    principalTable: "Users",
                    principalColumn: "Id");
                table.ForeignKey(
                    name: "FK_PlaceSubmissions_Users_SubmittedByUserId",
                    column: x => x.SubmittedByUserId,
                    principalTable: "Users",
                    principalColumn: "Id");
            });

        migrationBuilder.CreateTable(
            name: "UserFavorites",
            columns: table => new
            {
                UserId = table.Column<long>(type: "bigint", nullable: false),
                PlaceId = table.Column<long>(type: "bigint", nullable: false),
                CreatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                UpdatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                DeletedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: true),
                RowVersion = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_UserFavorites", x => new { x.UserId, x.PlaceId });
                table.ForeignKey(
                    name: "FK_UserFavorites_Places_PlaceId",
                    column: x => x.PlaceId,
                    principalTable: "Places",
                    principalColumn: "Id");
                table.ForeignKey(
                    name: "FK_UserFavorites_Users_UserId",
                    column: x => x.UserId,
                    principalTable: "Users",
                    principalColumn: "Id",
                    onDelete: ReferentialAction.Cascade);
            });

        migrationBuilder.CreateTable(
            name: "UserPlaceViews",
            columns: table => new
            {
                UserId = table.Column<long>(type: "bigint", nullable: false),
                PlaceId = table.Column<long>(type: "bigint", nullable: false),
                FirstViewedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                LastViewedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                ViewCount = table.Column<int>(type: "int", nullable: false, defaultValue: 1),
                UpdatedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: false, defaultValueSql: "SYSUTCDATETIME()"),
                DeletedAt = table.Column<DateTime>(type: "datetime2(3)", nullable: true),
                RowVersion = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_UserPlaceViews", x => new { x.UserId, x.PlaceId });
                table.CheckConstraint("CK_UserPlaceViews_ViewCount", "[ViewCount] >= 1");
                table.ForeignKey(
                    name: "FK_UserPlaceViews_Places_PlaceId",
                    column: x => x.PlaceId,
                    principalTable: "Places",
                    principalColumn: "Id");
                table.ForeignKey(
                    name: "FK_UserPlaceViews_Users_UserId",
                    column: x => x.UserId,
                    principalTable: "Users",
                    principalColumn: "Id",
                    onDelete: ReferentialAction.Cascade);
            });

        migrationBuilder.CreateIndex(
            name: "IX_Categories_Active_Sort",
            table: "Categories",
            columns: new[] { "IsActive", "SortOrder" });

        migrationBuilder.CreateIndex(
            name: "UX_Categories_Code",
            table: "Categories",
            column: "Code",
            unique: true);

        migrationBuilder.CreateIndex(
            name: "IX_Places_Category_Active",
            table: "Places",
            column: "CategoryId",
            filter: "[DeletedAt] IS NULL");

        migrationBuilder.CreateIndex(
            name: "IX_Places_OwnerUserId",
            table: "Places",
            column: "OwnerUserId");

        migrationBuilder.CreateIndex(
            name: "UX_Places_PublicId",
            table: "Places",
            column: "PublicId",
            unique: true);

        migrationBuilder.CreateIndex(
            name: "IX_PlaceSubmissions_CategoryId",
            table: "PlaceSubmissions",
            column: "CategoryId");

        migrationBuilder.CreateIndex(
            name: "IX_PlaceSubmissions_PlaceId",
            table: "PlaceSubmissions",
            column: "PlaceId");

        migrationBuilder.CreateIndex(
            name: "IX_PlaceSubmissions_ReviewedByUserId",
            table: "PlaceSubmissions",
            column: "ReviewedByUserId");

        migrationBuilder.CreateIndex(
            name: "IX_PlaceSubmissions_ReviewQueue",
            table: "PlaceSubmissions",
            columns: new[] { "Status", "CreatedAt" });

        migrationBuilder.CreateIndex(
            name: "IX_PlaceSubmissions_SubmittedByUserId",
            table: "PlaceSubmissions",
            column: "SubmittedByUserId");

        migrationBuilder.CreateIndex(
            name: "UX_PlaceSubmissions_PendingPerPlace",
            table: "PlaceSubmissions",
            column: "PlaceId",
            unique: true,
            filter: "[Status] = 'PENDING' AND [PlaceId] IS NOT NULL");

        migrationBuilder.CreateIndex(
            name: "UX_PlaceSubmissions_PublicId",
            table: "PlaceSubmissions",
            column: "PublicId",
            unique: true);

        migrationBuilder.CreateIndex(
            name: "IX_UserFavorites_PlaceId",
            table: "UserFavorites",
            column: "PlaceId");

        migrationBuilder.CreateIndex(
            name: "IX_UserFavorites_User_Created",
            table: "UserFavorites",
            columns: new[] { "UserId", "CreatedAt" },
            descending: new[] { false, true });

        migrationBuilder.CreateIndex(
            name: "IX_UserPlaceViews_PlaceId",
            table: "UserPlaceViews",
            column: "PlaceId");

        migrationBuilder.CreateIndex(
            name: "IX_UserPlaceViews_User_LastViewed",
            table: "UserPlaceViews",
            columns: new[] { "UserId", "LastViewedAt" },
            descending: new[] { false, true });

        migrationBuilder.CreateIndex(
            name: "UX_Users_Email_Active",
            table: "Users",
            column: "Email",
            unique: true,
            filter: "[DeletedAt] IS NULL");

        migrationBuilder.CreateIndex(
            name: "UX_Users_PublicId",
            table: "Users",
            column: "PublicId",
            unique: true);
    }

    /// <inheritdoc />
    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropTable(
            name: "PlaceSubmissions");

        migrationBuilder.DropTable(
            name: "Profiles");

        migrationBuilder.DropTable(
            name: "UserFavorites");

        migrationBuilder.DropTable(
            name: "UserPlaceViews");

        migrationBuilder.DropTable(
            name: "Places");

        migrationBuilder.DropTable(
            name: "Categories");

        migrationBuilder.DropTable(
            name: "Users");
    }
}
