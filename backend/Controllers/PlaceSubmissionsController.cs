using System.Security.Claims;
using backend.Authorization;
using backend.DTOs.PlaceSubmissions;
using backend.Models;
using backend.Services.ImageStorage;
using backend.Services.PlaceSubmissions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace backend.Controllers
{
  [ApiController]
  [Route("api/place-submissions")]
  public class PlaceSubmissionsController : ControllerBase
  {
    private readonly PlaceSubmissionService _placeSubmissionService;

    public PlaceSubmissionsController(PlaceSubmissionService placeSubmissionService)
    {
      _placeSubmissionService = placeSubmissionService;
    }

    [HttpGet]
    [Authorize(Policy = PlaceSubmissionPolicies.Read)]
    public async Task<ActionResult<IReadOnlyList<PlaceSubmissionResponseDto>>> GetPlaceSubmissions(
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var submissions = await _placeSubmissionService.GetAsync(
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return Ok(submissions);
    }

    [HttpGet("{publicId:guid}")]
    [Authorize(Policy = PlaceSubmissionPolicies.Read)]
    public async Task<ActionResult<PlaceSubmissionResponseDto>> GetByPublicId(
      [FromRoute] Guid publicId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var submission = await _placeSubmissionService.GetByPublicIdAsync(
        publicId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      if (submission is null)
      {
        return PlaceSubmissionNotFound(publicId);
      }

      return Ok(submission);
    }

    [HttpPost]
    [Authorize(Policy = PlaceSubmissionPolicies.Create)]
    [Consumes("application/json")]
    public async Task<IActionResult> Create(
      [FromBody] CreatePlaceSubmissionRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      return await CreateCoreAsync(
        requesterPublicId,
        isAdmin,
        request,
        null,
        cancellationToken);
    }

    [HttpPost]
    [Authorize(Policy = PlaceSubmissionPolicies.Create)]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(ImageUploadLimits.MaxRequestBytes)]
    [RequestFormLimits(MultipartBodyLengthLimit = ImageUploadLimits.MaxRequestBytes)]
    public async Task<IActionResult> CreateWithLogo(
      [FromForm] CreatePlaceSubmissionRequestDto request,
      [FromForm(Name = ImageUploadLimits.FilePartName)] IFormFile? file,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var fileError = ValidateLogoPart(file);
      if (fileError is not null)
      {
        return fileError;
      }

      if (file is null)
      {
        return await CreateCoreAsync(
          requesterPublicId,
          isAdmin,
          request,
          null,
          cancellationToken);
      }

      await using var logoContent = file.OpenReadStream();
      return await CreateCoreAsync(
        requesterPublicId,
        isAdmin,
        request,
        logoContent,
        cancellationToken);
    }

    [HttpPut("{publicId:guid}")]
    [Authorize(Policy = PlaceSubmissionPolicies.Update)]
    [Consumes("application/json")]
    public async Task<IActionResult> Update(
      [FromRoute] Guid publicId,
      [FromBody] UpdatePlaceSubmissionRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      return await UpdateCoreAsync(
        publicId,
        requesterPublicId,
        isAdmin,
        request,
        null,
        cancellationToken);
    }

    [HttpPut("{publicId:guid}")]
    [Authorize(Policy = PlaceSubmissionPolicies.Update)]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(ImageUploadLimits.MaxRequestBytes)]
    [RequestFormLimits(MultipartBodyLengthLimit = ImageUploadLimits.MaxRequestBytes)]
    public async Task<IActionResult> UpdateWithLogo(
      [FromRoute] Guid publicId,
      [FromForm] UpdatePlaceSubmissionRequestDto request,
      [FromForm(Name = ImageUploadLimits.FilePartName)] IFormFile? file,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var fileError = ValidateLogoPart(file);
      if (fileError is not null)
      {
        return fileError;
      }

      if (file is null)
      {
        return await UpdateCoreAsync(
          publicId,
          requesterPublicId,
          isAdmin,
          request,
          null,
          cancellationToken);
      }

      await using var logoContent = file.OpenReadStream();
      return await UpdateCoreAsync(
        publicId,
        requesterPublicId,
        isAdmin,
        request,
        logoContent,
        cancellationToken);
    }

    [HttpPost("{publicId:guid}/approve")]
    [Authorize(Policy = PlaceSubmissionPolicies.Review)]
    public async Task<IActionResult> Approve(
      [FromRoute] Guid publicId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var reviewerPublicId, out _))
      {
        return Unauthorized();
      }

      var result = await _placeSubmissionService.ApproveAsync(
        publicId,
        reviewerPublicId,
        cancellationToken);
      var submission = result.Submission;
      if (result.Failure == PlaceSubmissionFailure.None && submission is not null)
      {
        return Ok(submission);
      }

      return result.Failure switch
      {
        PlaceSubmissionFailure.Unauthorized => Unauthorized(),
        PlaceSubmissionFailure.NotFound => PlaceSubmissionNotFound(publicId),
        PlaceSubmissionFailure.NotPending => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission not reviewable",
          detail: "Only pending or rejected submissions can be approved."),
        PlaceSubmissionFailure.TargetPlaceUnavailable => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Target place unavailable",
          detail: "The place targeted by this submission was removed. Reject the submission instead."),
        PlaceSubmissionFailure.CategoryInactive => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Category inactive",
          detail: "The submission's category is inactive. Update the submission category before approving it."),
        PlaceSubmissionFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "A referenced record was removed by another request. Reload the submission and try again."),
        PlaceSubmissionFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission conflict",
          detail: "The submission or its place was modified by another request. Reload it and try again."),
        PlaceSubmissionFailure.StorageUnavailable => ImageStorageUnavailable(),
        _ => throw new InvalidOperationException("Unexpected place submission approval result.")
      };
    }

    [HttpPost("{publicId:guid}")]
    [Authorize(Policy = PlaceSubmissionPolicies.Review)]
    public async Task<IActionResult> Reject(
      [FromRoute] Guid publicId,
      [FromBody] RejectPlaceSubmissionRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var reviewerPublicId, out _))
      {
        return Unauthorized();
      }

      var result = await _placeSubmissionService.RejectAsync(
        publicId,
        reviewerPublicId,
        request,
        cancellationToken);
      var submission = result.Submission;
      if (result.Failure == PlaceSubmissionFailure.None && submission is not null)
      {
        return Ok(submission);
      }

      return result.Failure switch
      {
        PlaceSubmissionFailure.Validation => ValidationError(result.Errors),
        PlaceSubmissionFailure.Unauthorized => Unauthorized(),
        PlaceSubmissionFailure.NotFound => PlaceSubmissionNotFound(publicId),
        PlaceSubmissionFailure.NotPending => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission not reviewable",
          detail: "Only pending or approved submissions can be rejected."),
        PlaceSubmissionFailure.NotReversible => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Approved edit cannot be rejected",
          detail: "Only approved submissions that created their place can be rejected. The place's previous values are not stored, so an approved edit cannot be reverted."),
        PlaceSubmissionFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "A referenced record was removed by another request. Reload the submission and try again."),
        PlaceSubmissionFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission conflict",
          detail: "The submission was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected place submission rejection result.")
      };
    }

    [HttpDelete("{publicId:guid}")]
    [Authorize(Policy = PlaceSubmissionPolicies.Delete)]
    public async Task<IActionResult> Delete(
      [FromRoute] Guid publicId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _placeSubmissionService.DeleteAsync(
        publicId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return result.Failure switch
      {
        PlaceSubmissionFailure.None => NoContent(),
        PlaceSubmissionFailure.NotFound => PlaceSubmissionNotFound(publicId),
        PlaceSubmissionFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission conflict",
          detail: "The place submission was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected place submission deletion result.")
      };
    }

    [HttpDelete("{publicId:guid}/logo")]
    [Authorize(Policy = PlaceSubmissionPolicies.Update)]
    public async Task<IActionResult> RemoveLogo(
      [FromRoute] Guid publicId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _placeSubmissionService.RemoveLogoAsync(
        publicId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return result.Failure switch
      {
        PlaceSubmissionFailure.None => NoContent(),
        PlaceSubmissionFailure.NotFound => PlaceSubmissionNotFound(publicId),
        PlaceSubmissionFailure.NotPending => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission not pending",
          detail: "Members can update only pending submissions. Create a new submission instead."),
        PlaceSubmissionFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission conflict",
          detail: "The place submission was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected place submission logo removal result.")
      };
    }

    private async Task<IActionResult> CreateCoreAsync(
      Guid requesterPublicId,
      bool isAdmin,
      CreatePlaceSubmissionRequestDto request,
      Stream? logoContent,
      CancellationToken cancellationToken)
    {
      var result = await _placeSubmissionService.CreateAsync(
        requesterPublicId,
        isAdmin,
        request,
        logoContent,
        cancellationToken);
      var submission = result.Submission;
      if (result.Failure == PlaceSubmissionFailure.None && submission is not null)
      {
        return CreatedAtAction(
          nameof(GetByPublicId),
          new { publicId = submission.PublicId },
          submission);
      }

      return result.Failure switch
      {
        PlaceSubmissionFailure.Validation => ValidationError(result.Errors),
        PlaceSubmissionFailure.Unauthorized => Unauthorized(),
        PlaceSubmissionFailure.Forbidden => Problem(
          statusCode: StatusCodes.Status403Forbidden,
          title: "Place not owned",
          detail: "Members can submit updates only for places they own."),
        PlaceSubmissionFailure.PendingSubmissionExists => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Pending submission exists",
          detail: "A pending submission already exists for this place."),
        PlaceSubmissionFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "The selected category, place, or submitter was removed by another request. Reload it and try again."),
        PlaceSubmissionFailure.StorageUnavailable => ImageStorageUnavailable(),
        _ => throw new InvalidOperationException("Unexpected place submission creation result.")
      };
    }

    private async Task<IActionResult> UpdateCoreAsync(
      Guid publicId,
      Guid requesterPublicId,
      bool isAdmin,
      UpdatePlaceSubmissionRequestDto request,
      Stream? logoContent,
      CancellationToken cancellationToken)
    {
      var result = await _placeSubmissionService.UpdateAsync(
        publicId,
        requesterPublicId,
        isAdmin,
        request,
        logoContent,
        cancellationToken);
      var submission = result.Submission;
      if (result.Failure == PlaceSubmissionFailure.None && submission is not null)
      {
        return Ok(submission);
      }

      return result.Failure switch
      {
        PlaceSubmissionFailure.Validation => ValidationError(result.Errors),
        PlaceSubmissionFailure.NotFound => PlaceSubmissionNotFound(publicId),
        PlaceSubmissionFailure.NotPending => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission not pending",
          detail: "Members can update only pending submissions. Create a new submission instead."),
        PlaceSubmissionFailure.ReferenceConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Referenced record unavailable",
          detail: "The selected category was removed by another request. Reload it and try again."),
        PlaceSubmissionFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Place submission conflict",
          detail: "The place submission was modified by another request. Reload it and try again."),
        PlaceSubmissionFailure.StorageUnavailable => ImageStorageUnavailable(),
        _ => throw new InvalidOperationException("Unexpected place submission update result.")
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

    private bool TryGetRequester(out Guid requesterPublicId, out bool isAdmin)
    {
      requesterPublicId = Guid.Empty;
      isAdmin = false;

      var subject = User.FindFirstValue("sub");
      if (!Guid.TryParse(subject, out var publicId))
      {
        return false;
      }

      requesterPublicId = publicId;
      isAdmin = User.IsInRole(nameof(UserRole.Admin));
      return true;
    }

    private ObjectResult PlaceSubmissionNotFound(Guid publicId)
    {
      return Problem(
        statusCode: StatusCodes.Status404NotFound,
        title: "Place submission not found",
        detail: $"Place submission '{publicId}' was not found.");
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
