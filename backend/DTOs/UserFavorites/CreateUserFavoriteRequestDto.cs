namespace backend.DTOs.UserFavorites
{
  public class CreateUserFavoriteRequestDto
  {
    public Guid? UserPublicId { get; set; }
    public Guid? PlacePublicId { get; set; }
  }
}
