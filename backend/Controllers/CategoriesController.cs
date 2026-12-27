using backend.Authorization;
using backend.DTOs.Categories;
using backend.Services.Categories;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace backend.Controllers
{
  [ApiController]
  [Route("api/categories")]
  public class CategoriesController : ControllerBase
  {
    private readonly CategoryService _categoryService;

    public CategoriesController(CategoryService categoryService)
    {
      _categoryService = categoryService;
    }

    [HttpGet]
    [Authorize(Policy = CategoryPolicies.Read)]
    public async Task<ActionResult<IReadOnlyList<CategoryResponseDto>>> GetCategories(
      [FromQuery] bool includeInactive,
      CancellationToken cancellationToken)
    {
      var categories = await _categoryService.GetAsync(
        includeInactive,
        cancellationToken);
      return Ok(categories);
    }

    [HttpGet("{code}")]
    [Authorize(Policy = CategoryPolicies.Read)]
    public async Task<ActionResult<CategoryResponseDto>> GetByCode(
      [FromRoute] string code,
      CancellationToken cancellationToken)
    {
      var category = await _categoryService.GetByCodeAsync(code, cancellationToken);
      if (category is null)
      {
        return CategoryNotFound(code);
      }

      return Ok(category);
    }

    [HttpPost]
    [Authorize(Policy = CategoryPolicies.Manage)]
    public async Task<IActionResult> Create(
      [FromBody] CreateCategoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var result = await _categoryService.CreateAsync(request, cancellationToken);
      var category = result.Category;
      if (result.Failure == CategoryFailure.None && category is not null)
      {
        return CreatedAtAction(
          nameof(GetByCode),
          new { code = category.Code },
          category);
      }

      return result.Failure switch
      {
        CategoryFailure.Validation => ValidationError(result.Errors),
        CategoryFailure.CodeAlreadyExists => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Category code already exists",
          detail: "A category with this code already exists."),
        _ => throw new InvalidOperationException("Unexpected category creation result.")
      };
    }

    [HttpPut("{code}")]
    [Authorize(Policy = CategoryPolicies.Manage)]
    public async Task<IActionResult> Update(
      [FromRoute] string code,
      [FromBody] UpdateCategoryRequestDto request,
      CancellationToken cancellationToken)
    {
      var result = await _categoryService.UpdateAsync(
        code,
        request,
        cancellationToken);
      var category = result.Category;
      if (result.Failure == CategoryFailure.None && category is not null)
      {
        return Ok(category);
      }

      return result.Failure switch
      {
        CategoryFailure.Validation => ValidationError(result.Errors),
        CategoryFailure.NotFound => CategoryNotFound(code),
        CategoryFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Category conflict",
          detail: "The category was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected category update result.")
      };
    }

    [HttpDelete("{code}")]
    [Authorize(Policy = CategoryPolicies.Manage)]
    public async Task<IActionResult> Delete(
      [FromRoute] string code,
      CancellationToken cancellationToken)
    {
      var result = await _categoryService.DeleteAsync(code, cancellationToken);
      return result.Failure switch
      {
        CategoryFailure.None => NoContent(),
        CategoryFailure.NotFound => CategoryNotFound(code),
        CategoryFailure.InUse => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Category in use",
          detail: "Categories referenced by places or submissions cannot be deleted. Deactivate the category instead."),
        CategoryFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Category conflict",
          detail: "The category was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected category deletion result.")
      };
    }

    private ObjectResult CategoryNotFound(string code)
    {
      return Problem(
        statusCode: StatusCodes.Status404NotFound,
        title: "Category not found",
        detail: $"Category '{code}' was not found.");
    }

    private IActionResult ValidationError(IReadOnlyDictionary<string, string[]> errors)
    {
      var modelState = new ModelStateDictionary();
      foreach (var fieldErrors in errors)
      {
        foreach (var message in fieldErrors.Value)
        {
          modelState.AddModelError(fieldErrors.Key, message);
        }
      }

      return ValidationProblem(modelState);
    }
  }
}
