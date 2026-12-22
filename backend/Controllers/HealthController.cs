using backend.DTOs.Health;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers
{

  [ApiController]
  [Route("api/[controller]")]
  public class HealthController : ControllerBase
  {
    [HttpGet]
    public ActionResult<HealthResponseDto> Get()
    {
      return new HealthResponseDto() { Status = "Ok" };
    }
  }
}
