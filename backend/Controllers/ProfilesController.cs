using System.Security.Claims;
using backend.Authorization;
using backend.DTOs.Profiles;
using backend.Models;
using backend.Services.Profiles;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace backend.Controllers
{
  [ApiController]
  [Route("api/profiles")]
  public class ProfilesController : ControllerBase
  {
    private readonly ProfileService _profileService;

    public ProfilesController(ProfileService profileService)
    {
      _profileService = profileService;
    }

    [HttpGet]
    [Authorize(Policy = ProfilePolicies.Read)]
    public async Task<ActionResult<IReadOnlyList<ProfileResponseDto>>> GetProfiles(
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var profiles = await _profileService.GetAsync(
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return Ok(profiles);
    }

    [HttpGet("{userPublicId:guid}")]
    [Authorize(Policy = ProfilePolicies.Read)]
    public async Task<ActionResult<ProfileResponseDto>> GetByUserPublicId(
      [FromRoute] Guid userPublicId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var profile = await _profileService.GetByPublicIdAsync(
        userPublicId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      if (profile is null)
      {
        return ProfileNotFound(userPublicId);
      }

      return Ok(profile);
    }

    [HttpPost]
    [Authorize(Policy = ProfilePolicies.Create)]
    public async Task<IActionResult> Create(
      [FromBody] CreateProfileRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out _))
      {
        return Unauthorized();
      }

      var result = await _profileService.CreateAsync(
        requesterPublicId,
        request,
        cancellationToken);
      var profile = result.Profile;
      if (result.Failure == ProfileFailure.None && profile is not null)
      {
        return CreatedAtAction(
          nameof(GetByUserPublicId),
          new { userPublicId = profile.UserPublicId },
          profile);
      }

      return result.Failure switch
      {
        ProfileFailure.Validation => ValidationError(result.Errors),
        ProfileFailure.Unauthorized => Unauthorized(),
        ProfileFailure.EmailAlreadyRegistered => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Email already registered",
          detail: "An account with this email already exists."),
        _ => throw new InvalidOperationException("Unexpected profile creation result.")
      };
    }

    [HttpPut("{userPublicId:guid}")]
    [Authorize(Policy = ProfilePolicies.Update)]
    public async Task<IActionResult> Update(
      [FromRoute] Guid userPublicId,
      [FromBody] UpdateProfileRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _profileService.UpdateAsync(
        userPublicId,
        requesterPublicId,
        isAdmin,
        request,
        cancellationToken);
      var profile = result.Profile;
      if (result.Failure == ProfileFailure.None && profile is not null)
      {
        return Ok(profile);
      }

      return result.Failure switch
      {
        ProfileFailure.Validation => ValidationError(result.Errors),
        ProfileFailure.Unauthorized => Unauthorized(),
        ProfileFailure.NotFound => ProfileNotFound(userPublicId),
        ProfileFailure.EmailAlreadyRegistered => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Email already registered",
          detail: "An account with this email already exists."),
        ProfileFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Profile conflict",
          detail: "The profile or account was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected profile update result.")
      };
    }

    [HttpPut("{userPublicId:guid}/password")]
    [Authorize(Policy = ProfilePolicies.Update)]
    public async Task<IActionResult> UpdatePassword(
      [FromRoute] Guid userPublicId,
      [FromBody] UpdatePasswordRequestDto request,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _profileService.UpdatePasswordAsync(
        userPublicId,
        requesterPublicId,
        isAdmin,
        request,
        cancellationToken);

      return result.Failure switch
      {
        ProfileFailure.None => NoContent(),
        ProfileFailure.Validation => ValidationError(result.Errors),
        ProfileFailure.Unauthorized => Unauthorized(),
        ProfileFailure.NotFound => ProfileNotFound(userPublicId),
        ProfileFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Profile conflict",
          detail: "The account was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected profile password update result.")
      };
    }

    [HttpDelete("{userPublicId:guid}")]
    [Authorize(Policy = ProfilePolicies.Delete)]
    public async Task<IActionResult> Delete(
      [FromRoute] Guid userPublicId,
      CancellationToken cancellationToken)
    {
      if (!TryGetRequester(out var requesterPublicId, out var isAdmin))
      {
        return Unauthorized();
      }

      var result = await _profileService.DeleteAsync(
        userPublicId,
        requesterPublicId,
        isAdmin,
        cancellationToken);
      return result.Failure switch
      {
        ProfileFailure.None => NoContent(),
        ProfileFailure.Unauthorized => Unauthorized(),
        ProfileFailure.NotFound => ProfileNotFound(userPublicId),
        ProfileFailure.ConcurrencyConflict => Problem(
          statusCode: StatusCodes.Status409Conflict,
          title: "Profile conflict",
          detail: "The account was modified by another request. Reload it and try again."),
        _ => throw new InvalidOperationException("Unexpected profile deletion result.")
      };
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

    private ObjectResult ProfileNotFound(Guid userPublicId)
    {
      return Problem(
        statusCode: StatusCodes.Status404NotFound,
        title: "Profile not found",
        detail: $"Profile for user '{userPublicId}' was not found.");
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
