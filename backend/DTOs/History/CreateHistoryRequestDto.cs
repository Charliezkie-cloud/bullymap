namespace backend.DTOs.History
{
  public class CreateHistoryRequestDto
  {
    public Guid? PlacePublicId { get; set; }
    public Guid? UserPublicId { get; set; }
  }
}
