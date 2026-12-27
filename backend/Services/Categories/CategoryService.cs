using System.Text.RegularExpressions;
using backend.Data;
using backend.DTOs.Categories;
using backend.Models;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace backend.Services.Categories
{
  public class CategoryService
  {
    private const int CodeMaxLength = 50;
    private const int NameMaxLength = 100;
    private const int IconKeyMaxLength = 50;

    private static readonly Regex CodePattern = new(
      @"\A[A-Z0-9_]+\z",
      RegexOptions.CultureInvariant);

    private static readonly Regex IconKeyPattern = new(
      @"\A[a-z0-9_]+\z",
      RegexOptions.CultureInvariant);

    private readonly ApplicationDbContext _dbContext;

    public CategoryService(ApplicationDbContext dbContext)
    {
      _dbContext = dbContext;
    }

    public async Task<IReadOnlyList<CategoryResponseDto>> GetAsync(
      bool includeInactive,
      CancellationToken cancellationToken)
    {
      var query = _dbContext.Categories.AsNoTracking();
      if (!includeInactive)
      {
        query = query.Where(category => category.IsActive);
      }

      var categories = await query
        .OrderBy(category => category.SortOrder)
        .ThenBy(category => category.Name)
        .ThenBy(category => category.Code)
        .ToListAsync(cancellationToken);

      return categories.Select(ToResponse).ToList();
    }

    public async Task<CategoryResponseDto?> GetByCodeAsync(
      string code,
      CancellationToken cancellationToken)
    {
      var category = await _dbContext.Categories
        .AsNoTracking()
        .FirstOrDefaultAsync(category => category.Code == code, cancellationToken);

      return category is null ? null : ToResponse(category);
    }

    public async Task<CategoryResult> CreateAsync(
      CreateCategoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var errors = new Dictionary<string, string[]>();
      var code = NormalizeCode(request.Code, errors);
      var fields = NormalizeFields(
        request.Name,
        request.IconKey,
        request.SortOrder,
        request.IsActive,
        isCreate: true,
        errors);

      if (code is null || fields is null)
      {
        return CategoryResult.Validation(errors);
      }

      var codeExists = await _dbContext.Categories.AnyAsync(
        category => category.Code == code,
        cancellationToken);
      if (codeExists)
      {
        return CategoryResult.CodeAlreadyExists();
      }

      var now = DateTime.UtcNow;
      var category = new Category
      {
        Code = code,
        Name = fields.Name,
        IconKey = fields.IconKey,
        SortOrder = fields.SortOrder,
        IsActive = fields.IsActive,
        CreatedAt = now,
        UpdatedAt = now
      };

      _dbContext.Categories.Add(category);

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateException exception) when (IsUniqueCodeViolation(exception))
      {
        return CategoryResult.CodeAlreadyExists();
      }

      return CategoryResult.Success(ToResponse(category));
    }

    public async Task<CategoryResult> UpdateAsync(
      string code,
      UpdateCategoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var errors = new Dictionary<string, string[]>();
      var fields = NormalizeFields(
        request.Name,
        request.IconKey,
        request.SortOrder,
        request.IsActive,
        isCreate: false,
        errors);

      if (fields is null)
      {
        return CategoryResult.Validation(errors);
      }

      var category = await _dbContext.Categories.FirstOrDefaultAsync(
        category => category.Code == code,
        cancellationToken);
      if (category is null)
      {
        return CategoryResult.NotFound();
      }

      category.Name = fields.Name;
      category.IconKey = fields.IconKey;
      category.SortOrder = fields.SortOrder;
      category.IsActive = fields.IsActive;
      category.UpdatedAt = DateTime.UtcNow;

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateConcurrencyException)
      {
        return CategoryResult.ConcurrencyConflict();
      }

      return CategoryResult.Success(ToResponse(category));
    }

    public async Task<CategoryResult> DeleteAsync(
      string code,
      CancellationToken cancellationToken)
    {
      var category = await _dbContext.Categories.FirstOrDefaultAsync(
        category => category.Code == code,
        cancellationToken);
      if (category is null)
      {
        return CategoryResult.NotFound();
      }

      var categoryInUse = await _dbContext.Places.AnyAsync(
        place => place.CategoryId == category.Id,
        cancellationToken);
      if (!categoryInUse)
      {
        categoryInUse = await _dbContext.PlaceSubmissions.AnyAsync(
          submission => submission.CategoryId == category.Id,
          cancellationToken);
      }

      if (categoryInUse)
      {
        return CategoryResult.InUse();
      }

      _dbContext.Categories.Remove(category);

      try
      {
        await _dbContext.SaveChangesAsync(cancellationToken);
      }
      catch (DbUpdateException exception) when (IsForeignKeyViolation(exception))
      {
        return CategoryResult.InUse();
      }
      catch (DbUpdateConcurrencyException)
      {
        return CategoryResult.ConcurrencyConflict();
      }

      return CategoryResult.Success();
    }

    private static string? NormalizeCode(
      string? rawCode,
      IDictionary<string, string[]> errors)
    {
      var code = rawCode?.Trim() ?? string.Empty;
      if (string.IsNullOrEmpty(code))
      {
        errors["code"] = ["Code is required."];
        return null;
      }

      if (code.Length > CodeMaxLength)
      {
        errors["code"] = [$"Code must be at most {CodeMaxLength} characters."];
        return null;
      }

      if (!CodePattern.IsMatch(code))
      {
        errors["code"] = ["Code must contain only uppercase ASCII letters, digits, and underscores."];
        return null;
      }

      return code;
    }

    private static CategoryFields? NormalizeFields(
      string? rawName,
      string? rawIconKey,
      int? rawSortOrder,
      bool? rawIsActive,
      bool isCreate,
      Dictionary<string, string[]> errors)
    {
      var name = rawName?.Trim() ?? string.Empty;
      if (string.IsNullOrWhiteSpace(name))
      {
        errors["name"] = ["Name is required."];
      }
      else if (name.Length > NameMaxLength)
      {
        errors["name"] = [$"Name must be at most {NameMaxLength} characters."];
      }

      var iconKey = rawIconKey?.Trim();
      if (string.IsNullOrEmpty(iconKey))
      {
        iconKey = null;
      }
      else if (iconKey.Length > IconKeyMaxLength)
      {
        errors["iconKey"] = [$"Icon key must be at most {IconKeyMaxLength} characters."];
      }
      else if (!IconKeyPattern.IsMatch(iconKey))
      {
        errors["iconKey"] = ["Icon key must contain only lowercase ASCII letters, digits, and underscores."];
      }

      var sortOrder = rawSortOrder ?? 0;
      if (!isCreate && rawSortOrder is null)
      {
        errors["sortOrder"] = ["Sort order is required."];
      }

      var isActive = rawIsActive ?? true;
      if (!isCreate && rawIsActive is null)
      {
        errors["isActive"] = ["Active state is required."];
      }

      if (errors.Count > 0)
      {
        return null;
      }

      return new CategoryFields(name, iconKey, sortOrder, isActive);
    }

    private static CategoryResponseDto ToResponse(Category category)
    {
      return new CategoryResponseDto
      {
        Code = category.Code,
        Name = category.Name,
        IconKey = category.IconKey,
        SortOrder = category.SortOrder,
        IsActive = category.IsActive,
        CreatedAt = DateTime.SpecifyKind(category.CreatedAt, DateTimeKind.Utc),
        UpdatedAt = DateTime.SpecifyKind(category.UpdatedAt, DateTimeKind.Utc)
      };
    }

    private static bool IsUniqueCodeViolation(DbUpdateException exception)
    {
      return exception.InnerException is SqlException { Number: 2601 or 2627 };
    }

    private static bool IsForeignKeyViolation(DbUpdateException exception)
    {
      return exception.InnerException is SqlException { Number: 547 };
    }

    private sealed class CategoryFields
    {
      public CategoryFields(
        string name,
        string? iconKey,
        int sortOrder,
        bool isActive)
      {
        Name = name;
        IconKey = iconKey;
        SortOrder = sortOrder;
        IsActive = isActive;
      }

      public string Name { get; }
      public string? IconKey { get; }
      public int SortOrder { get; }
      public bool IsActive { get; }
    }
  }
}
