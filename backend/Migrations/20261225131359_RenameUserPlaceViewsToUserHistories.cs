using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace backend.Migrations;

/// <inheritdoc />
public partial class _20261225131359_RenameUserPlaceViewsToUserHistories : Migration
{
    /// <inheritdoc />
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.RenameTable(
            name: "UserPlaceViews",
            newName: "UserHistories");

        migrationBuilder.DropForeignKey(
            name: "FK_UserPlaceViews_Places_PlaceId",
            table: "UserHistories");

        migrationBuilder.DropForeignKey(
            name: "FK_UserPlaceViews_Users_UserId",
            table: "UserHistories");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserPlaceViews_ViewCount",
            table: "UserHistories");

        migrationBuilder.DropPrimaryKey(
            name: "PK_UserPlaceViews",
            table: "UserHistories");

        migrationBuilder.AddPrimaryKey(
            name: "PK_UserHistories",
            table: "UserHistories",
            columns: new[] { "UserId", "PlaceId" });

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserHistories_ViewCount",
            table: "UserHistories",
            sql: "[ViewCount] >= 1");

        migrationBuilder.AddForeignKey(
            name: "FK_UserHistories_Places_PlaceId",
            table: "UserHistories",
            column: "PlaceId",
            principalTable: "Places",
            principalColumn: "Id");

        migrationBuilder.AddForeignKey(
            name: "FK_UserHistories_Users_UserId",
            table: "UserHistories",
            column: "UserId",
            principalTable: "Users",
            principalColumn: "Id",
            onDelete: ReferentialAction.Cascade);

        migrationBuilder.RenameIndex(
            name: "IX_UserPlaceViews_PlaceId",
            newName: "IX_UserHistories_PlaceId",
            table: "UserHistories");

        migrationBuilder.RenameIndex(
            name: "IX_UserPlaceViews_User_LastViewed",
            newName: "IX_UserHistories_User_LastViewed",
            table: "UserHistories");
    }

    /// <inheritdoc />
    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.RenameTable(
            name: "UserHistories",
            newName: "UserPlaceViews");

        migrationBuilder.DropForeignKey(
            name: "FK_UserHistories_Places_PlaceId",
            table: "UserPlaceViews");

        migrationBuilder.DropForeignKey(
            name: "FK_UserHistories_Users_UserId",
            table: "UserPlaceViews");

        migrationBuilder.DropCheckConstraint(
            name: "CK_UserHistories_ViewCount",
            table: "UserPlaceViews");

        migrationBuilder.DropPrimaryKey(
            name: "PK_UserHistories",
            table: "UserPlaceViews");

        migrationBuilder.AddPrimaryKey(
            name: "PK_UserPlaceViews",
            table: "UserPlaceViews",
            columns: new[] { "UserId", "PlaceId" });

        migrationBuilder.AddCheckConstraint(
            name: "CK_UserPlaceViews_ViewCount",
            table: "UserPlaceViews",
            sql: "[ViewCount] >= 1");

        migrationBuilder.AddForeignKey(
            name: "FK_UserPlaceViews_Places_PlaceId",
            table: "UserPlaceViews",
            column: "PlaceId",
            principalTable: "Places",
            principalColumn: "Id");

        migrationBuilder.AddForeignKey(
            name: "FK_UserPlaceViews_Users_UserId",
            table: "UserPlaceViews",
            column: "UserId",
            principalTable: "Users",
            principalColumn: "Id",
            onDelete: ReferentialAction.Cascade);

        migrationBuilder.RenameIndex(
            name: "IX_UserHistories_PlaceId",
            newName: "IX_UserPlaceViews_PlaceId",
            table: "UserPlaceViews");

        migrationBuilder.RenameIndex(
            name: "IX_UserHistories_User_LastViewed",
            newName: "IX_UserPlaceViews_User_LastViewed",
            table: "UserPlaceViews");
    }
}
