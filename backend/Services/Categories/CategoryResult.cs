using backend.DTOs.Categories;

namespace backend.Services.Categories
{
  public class CategoryResult
  {
    private CategoryResult(
      CategoryFailure failure,
      CategoryResponseDto? category,
      IReadOnlyDictionary<string, string[]> errors)
    {
      Failure = failure;
      Category = category;
      Errors = errors;
    }

    public CategoryFailure Failure { get; }
    public CategoryResponseDto? Category { get; }
    public IReadOnlyDictionary<string, string[]> Errors { get; }

    public static CategoryResult Success(CategoryResponseDto category)
    {
      return new CategoryResult(
        CategoryFailure.None,
        category,
        new Dictionary<string, string[]>());
    }

    public static CategoryResult Success()
    {
      return new CategoryResult(
        CategoryFailure.None,
        null,
        new Dictionary<string, string[]>());
    }

    public static CategoryResult Validation(IReadOnlyDictionary<string, string[]> errors)
    {
      return new CategoryResult(CategoryFailure.Validation, null, errors);
    }

    public static CategoryResult NotFound()
    {
      return new CategoryResult(
        CategoryFailure.NotFound,
        null,
        new Dictionary<string, string[]>());
    }

    public static CategoryResult CodeAlreadyExists()
    {
      return new CategoryResult(
        CategoryFailure.CodeAlreadyExists,
        null,
        new Dictionary<string, string[]>());
    }

    public static CategoryResult InUse()
    {
      return new CategoryResult(
        CategoryFailure.InUse,
        null,
        new Dictionary<string, string[]>());
    }

    public static CategoryResult ConcurrencyConflict()
    {
      return new CategoryResult(
        CategoryFailure.ConcurrencyConflict,
        null,
        new Dictionary<string, string[]>());
    }
  }
}
