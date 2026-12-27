using backend.Authorization;
using backend.DTOs.Places;
using backend.Services.ImageStorage;
using backend.Services.Places;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace backend.Controllers
{
  [ApiController]
  [Route("api/places")]
  public class PlacesController : ControllerBase
  {
    private readonly PlaceService _placeService;

    public PlacesController(PlaceService placeService)
    {
      _placeService = placeService;
    }

    [HttpGet]
    [Authorize(Policy = PlacePolicies.Read)]
    public async Task<ActionResult<IReadOnlyList<PlaceResponseDto>>> GetPlaces(
      CancellationToken cancellationToken)
    {
      var places = await _placeService.GetAsync(cancellationToken);
      return Ok(places);
    }

    [HttpGet("{publicId:guid}")]
    [Authorize(Policy = PlacePolicies.Read)]
    public async Task<ActionResult<PlaceResponseDto>> GetByPublicId(
      [FromRoute] Guid publicId,
      CancellationToken cancellationToken)
    {
      var place = await _placeService.GetByPublicIdAsync(
        publicId,
        cancellationToken);
      if (place is null)
      {
        return PlaceNotFound(publicId);
      }

      return Ok(place);
    }

    [HttpPost]
    [Authorize(Policy = PlacePolicies.Manage)]
    [Consumes("application/json")]
    public Task<IActionResult> Create(
      [FromBody] CreatePlaceRequestDto request,
      CancellationToken cancellationToken)
    {
      return CreateCoreAsync(request, null, cancellationToken);
    }

    [HttpPost]
    [Authorize(Policy = PlacePolicies.Manage)]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(ImageUploadLimits.MaxRequestBytes)]
    [RequestFormLimits(MultipartBodyLengthLimit = ImageUploadLimits.MaxRequestBytes)]
    public async Task<IActionResult> CreateWithLogo(
      [FromForm] CreatePlaceRequestDto request,
      [FromForm(Name = ImageUploadLimits.FilePartName)] IFormFile? file,
      CancellationToken cancellationToken)
    {
      var fileError = ValidateLogoPart(file);
      if (fileError is not null)
      {
        return fileError;
      }

      if (file is null)
      {
        return await CreateCoreAsync(request, null, cancellationToken);
      }

      await using var logoContent = file.OpenReadStream();
      return await CreateCoreAsync(request, logoContent, cancellationToken);
    }

    [HttpPut("{publicId:guid}")]
    [Authorize(Policy = PlacePolicies.Manage)]
    [Consumes("application/json")]
    public Task<IActionResult> Update(
      [FromRoute] Guid publicId,
      [FromBody] UpdatePlaceRequestDto request,
      CancellationToken cancellationToken)
    {
      return UpdateCoreAsync(publicId, request, null, cancellationToken);
    }

    [HttpPut("{publicId:guid}")]
    [Authorize(Policy = PlacePolicies.Manage)]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(ImageUploadLimits.MaxRequestBytes)]
    [RequestFormLimits(MultipartBodyLengthLimit = ImageUploadLimits.MaxRequestBytes)]
    public async Task<IActionResult> UpdateWithLogo(
      [FromRoute] Guid publicId,
      [FromForm] UpdatePlaceRequestDto request,
      [FromForm(Name = ImageUploadLimits.FilePartName)] IFormFile? file,
      CancellationToken cancellationToken)
    {
      var fileError = ValidateLogoPart(file);
      if (fileError is not null)
      {
        return fileError;
      }

      if (file is null)
      {
        return await UpdateCoreAsync(publicId, request, null, cancellationToken);
      }

      await using var logoContent = file.OpenReadStream();
      return await UpdateCoreAsync(publicId, request, logoContent, cancellationToken);
    }

    [HttpDelete("{publicId:guid}")]
    [Authorize(Policy = PlacePolicies.Manage)]
    public async Task<IActionResult> Delete(
      [FromRoute] Guid publicId,
      CancellationToken cancellationToken)
    {
      var result = await _placeService.DeleteAsync(publicId, cancellationToken);
      return result.Failure switch
      {
        PlaceFailure.None => NoContent(),
        PlaceFailure.NotFound => PlaceNotFound(publicId),
        PlaceFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place conflict",
          detail: "The place was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected place deletion result.")
      };
    }

    [HttpDelete("{publicId:guid}/logo")]
    [Authorize(Policy = PlacePolicies.Manage)]
    public async Task<IActionResult> RemoveLogo(
      [FromRoute] Guid publicId,
      CancellationToken cancellationToken)
    {
      var result = await _placeService.RemoveLogoAsync(publicId, cancellationToken);
      return result.Failure switch
      {
        PlaceFailure.None => NoContent(),
        PlaceFailure.NotFound => PlaceNotFound(publicId),
        PlaceFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place conflict",
          detail: "The place was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected place logo removal result.")
      };
    }

    private async Task<IActionResult> CreateCoreAsync(
      CreatePlaceRequestDto request,
      Stream? logoContent,
      CancellationToken cancellationToken)
    {
      var result = await _placeService.CreateAsync(
        request,
        logoContent,
        cancellationToken);
      var place = result.Place;
      if (result.Failure == PlaceFailure.None && place is not null)
      {
        return CreatedAtAction(
          nameof(GetByPublicId),
          new { publicId = place.PublicId },
          place);
      }

      return result.Failure switch
      {
        PlaceFailure.Validation => ValidationError(result.Errors),
        PlaceFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "The selected category or owner was removed by another request. Reload it and try again."),
        PlaceFailure.StorageUnavailable => ImageStorageUnavailable(),
        _ => throw new InvalidOperationException("Unexpected place creation result.")
      };
    }

    private async Task<IActionResult> UpdateCoreAsync(
      Guid publicId,
      UpdatePlaceRequestDto request,
      Stream? logoContent,
      CancellationToken cancellationToken)
    {
      var result = await _placeService.UpdateAsync(
        publicId,
        request,
        logoContent,
        cancellationToken);
      var place = result.Place;
      if (result.Failure == PlaceFailure.None && place is not null)
      {
        return Ok(place);
      }

      return result.Failure switch
      {
        PlaceFailure.Validation => ValidationError(result.Errors),
        PlaceFailure.NotFound => PlaceNotFound(publicId),
        PlaceFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "The selected category or owner was removed by another request. Reload it and try again."),
        PlaceFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place conflict",
          detail: "The place was modified by another request. Reload it and try again."),
        PlaceFailure.StorageUnavailable => ImageStorageUnavailable(),
        _ => throw new InvalidOperationException("Unexpected place update result.")
      };
    }

    private IActionResult? ValidateLogoPart(IFormFile? file)
    {
      if (Request.Form.Files.Count > 1)
      {
        return LogoFileError("Only one logo file is allowed.");
      }

      if (Request.Form.Files.Count == 1 && file is null)
      {
        return LogoFileError("The logo file part must be named 'file'.");
      }

      if (file is not null && file.Length > ImageUploadLimits.MaxFileBytes)
      {
        return Problem(
          statusCode: StatusCodes.Status413PayloadTooLarge,
          title: "Logo image too large",
          detail: "Logo image must be at most 5 MB.");
      }

      return null;
    }

    private IActionResult LogoFileError(string message)
    {
      var modelState = new ModelStateDictionary();
      modelState.AddModelError(ImageUploadLimits.FilePartName, message);
      return ValidationProblem(modelState);
    }

    private ObjectResult ImageStorageUnavailable()
    {
      return Problem(
        statusCode: StatusCodes.Status503ServiceUnavailable,
        title: "Image storage unavailable",
        detail: "The logo image could not be stored. Try again later.");
    }

    private ObjectResult PlaceNotFound(Guid publicId)
    {
      return Problem(
        statusCode: StatusCodes.Status404NotFound,
        title: "Place not found",
        detail: $"Place '{publicId}' was not found.");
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
